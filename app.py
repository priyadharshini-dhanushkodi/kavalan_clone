from __future__ import annotations

import difflib
import math
from heapq import heappop, heappush
from typing import Any, Dict, List, Optional, Tuple, Union

import numpy as np
import pandas as pd
from flask import Flask, jsonify, request
from flask_cors import CORS
from sklearn.neighbors import NearestNeighbors

app = Flask(__name__)
CORS(app)


DATA_DIR = "."
ACCIDENTS_CSV = f"{DATA_DIR}/madurai_accidents_full.csv"
HOSPITALS_CSV = f"{DATA_DIR}/madurai_hospitals_per_road.csv"
LIQUOR_CSV = f"{DATA_DIR}/madurai_liquor_shops.csv"
POLICE_CSV = f"{DATA_DIR}/madurai_police_stations_per_road.csv"
STREETLIGHTS_CSV = f"{DATA_DIR}/madurai_streetlights.csv"


class SafestPathEngine:
    def __init__(self) -> None:
        self._loaded = False
        self._build_error: Optional[str] = None

        # Populated in _load_and_build()
        self.nodes: pd.DataFrame = pd.DataFrame()
        self.coords_rad: np.ndarray = np.empty((0, 2), dtype=np.float64)
        self.acc_nn: Optional[NearestNeighbors] = None
        self.adj: List[List[Tuple[int, float]]] = []
        self.road_name_to_node_idx: Dict[str, int] = {}

    @staticmethod
    def _haversine_m_to_rad(m: float) -> float:
        # kept for completeness; we mostly use haversine metric from sklearn
        return m / 6371000.0

    @staticmethod
    def _normalize_01(values: pd.Series) -> pd.Series:
        vmin = float(values.min())
        vmax = float(values.max())
        if math.isclose(vmin, vmax):
            return pd.Series(np.zeros(len(values), dtype=np.float64), index=values.index)
        return (values - vmin) / (vmax - vmin)

    def _load_and_build(self) -> None:
        try:
            accidents = pd.read_csv(ACCIDENTS_CSV)
            hospitals = pd.read_csv(HOSPITALS_CSV)
            liquor = pd.read_csv(LIQUOR_CSV)
            police = pd.read_csv(POLICE_CSV)
            streetlights = pd.read_csv(STREETLIGHTS_CSV)
        except Exception as e:  # pragma: no cover
            self._build_error = f"Failed to load CSV datasets: {e}"
            raise

        keep_acc = [
            "latitude",
            "longitude",
            "road_name",
            "accident_severity_score_0_10",
        ]
        keep_hosp = ["latitude", "longitude", "road_name", "hospital_count_within_1500m"]
        keep_liq = ["latitude", "longitude", "road_name", "liquor_shop_count"]
        keep_pol = ["latitude", "longitude", "road_name", "police_station_count_within_1500m"]
        keep_str = ["latitude", "longitude", "road_name", "streetlight_count"]

        # Normalize numeric types
        for df in (accidents, hospitals, liquor, police, streetlights):
            df["latitude"] = df["latitude"].astype(float)
            df["longitude"] = df["longitude"].astype(float)

        accidents = accidents[keep_acc].copy()
        hospitals = hospitals[keep_hosp].copy()
        liquor = liquor[keep_liq].copy()
        police = police[keep_pol].copy()
        streetlights = streetlights[keep_str].copy()

        # Use rounded lat/lng keys to robustly join across CSV exports.
        def key(df: pd.DataFrame) -> pd.Series:
            return (df["latitude"].round(6).astype(str) + "," + df["longitude"].round(6).astype(str))

        accidents["node_key"] = key(accidents)
        hospitals["node_key"] = key(hospitals)
        liquor["node_key"] = key(liquor)
        police["node_key"] = key(police)
        streetlights["node_key"] = key(streetlights)

        nodes = accidents.merge(
            hospitals[["node_key", "hospital_count_within_1500m"]], on="node_key", how="left"
        ).merge(
            liquor[["node_key", "liquor_shop_count"]], on="node_key", how="left"
        ).merge(
            police[["node_key", "police_station_count_within_1500m"]], on="node_key", how="left"
        ).merge(
            streetlights[["node_key", "streetlight_count"]], on="node_key", how="left"
        )

        # Fill missing hazard features with 0
        for c in [
            "hospital_count_within_1500m",
            "liquor_shop_count",
            "police_station_count_within_1500m",
            "streetlight_count",
        ]:
            if c not in nodes.columns:
                nodes[c] = 0
            nodes[c] = nodes[c].fillna(0)
            nodes[c] = nodes[c].astype(float)

        # Risk model:
        # - Accident severity increases risk
        # - Liquor shops increase risk
        # - Fewer streetlights increase risk (1 - streetlight_norm)
        # - Fewer hospitals increase risk (1 - hospital_norm)
        # - Fewer police stations increase risk (1 - police_norm)
        acc_norm = self._normalize_01(nodes["accident_severity_score_0_10"])
        liq_norm = self._normalize_01(nodes["liquor_shop_count"])
        street_norm = self._normalize_01(nodes["streetlight_count"])
        hosp_norm = self._normalize_01(nodes["hospital_count_within_1500m"])
        police_norm = self._normalize_01(nodes["police_station_count_within_1500m"])

        w_acc = 0.45
        w_liq = 0.25
        w_dark = 0.15
        w_hosp = 0.10
        w_pol = 0.05

        # All components in [0,1]
        risk = (
            w_acc * acc_norm
            + w_liq * liq_norm
            + w_dark * (1.0 - street_norm)
            + w_hosp * (1.0 - hosp_norm)
            + w_pol * (1.0 - police_norm)
        )
        nodes["risk"] = risk.astype(np.float64)

        self.nodes = nodes[["latitude", "longitude", "road_name", "risk", "node_key"]].copy()

        coords = self.nodes[["latitude", "longitude"]].to_numpy(dtype=np.float64)
        coords_rad = np.radians(coords)
        self.coords_rad = coords_rad

        # Nearest-neighbor model for mapping arbitrary points -> nearest node
        self.acc_nn = NearestNeighbors(metric="haversine", algorithm="ball_tree")
        self.acc_nn.fit(self.coords_rad)

        # Precompute mapping from exact road_name -> representative node index.
        # This lets us resolve road_name inputs quickly and enables fuzzy matching.
        grouped = self.nodes.groupby("road_name")[["latitude", "longitude"]].mean()
        for road, row in grouped.iterrows():
            idx = self._nearest_node_index(float(row["latitude"]), float(row["longitude"]))
            self.road_name_to_node_idx[str(road)] = idx

        # Build sparse graph adjacency using kNN + distance threshold
        k = 8
        max_edge_m = 650  # keep graph connected but avoid too many long detours
        nn = NearestNeighbors(n_neighbors=k + 1, metric="haversine", algorithm="ball_tree")
        nn.fit(self.coords_rad)
        dists_rad, idxs = nn.kneighbors(self.coords_rad, return_distance=True)
        dists_m = dists_rad * 6371000.0

        risk_arr = self.nodes["risk"].to_numpy(dtype=np.float64)
        self.adj = [[] for _ in range(len(self.nodes))]

        w_risk = 1.0
        w_dist = 0.15

        # Normalize distance term by max_edge_m so it stays roughly within [0, w_dist]
        for i in range(len(self.nodes)):
            for neighbor_pos in range(1, k + 1):  # skip itself at index 0
                j = int(idxs[i][neighbor_pos])
                dist_m = float(dists_m[i][neighbor_pos])
                if dist_m <= max_edge_m:
                    avg_risk = float((risk_arr[i] + risk_arr[j]) / 2.0)
                    edge_cost = w_risk * avg_risk + w_dist * (dist_m / max_edge_m)
                    self.adj[i].append((j, edge_cost))

        self._loaded = True

    def ensure_loaded(self) -> None:
        if self._loaded:
            return
        self._load_and_build()

    def _parse_point(self, value: Any) -> Tuple[Optional[float], Optional[float], Optional[str]]:
        """
        Supports:
        - {lat: ..., lng: ...}
        - {latitude: ..., longitude: ...}
        - "lat,lng"
        - "lat lng"
        - road_name string
        """
        if isinstance(value, dict):
            lat = value.get("lat", value.get("latitude"))
            lng = value.get("lng", value.get("longitude"))
            road_name = value.get("road_name")
            if lat is not None and lng is not None:
                return float(lat), float(lng), None
            return None, None, road_name if isinstance(road_name, str) else None

        if isinstance(value, str):
            s = value.strip()
            # Try "lat,lng" or "lat lng"
            if "," in s or " " in s:
                for sep in (",", " "):
                    if sep in s:
                        parts = [p.strip() for p in s.split(sep) if p.strip()]
                        if len(parts) == 2:
                            try:
                                return float(parts[0]), float(parts[1]), None
                            except ValueError:
                                pass
            # Otherwise treat as road name
            return None, None, s

        return None, None, None

    def _nearest_node_index(self, lat: float, lng: float) -> int:
        assert self.acc_nn is not None
        point_rad = np.radians(np.array([[lat, lng]], dtype=np.float64))
        dist_rad, idx = self.acc_nn.kneighbors(point_rad, return_distance=True)
        # idx shape: (1,1)
        return int(idx[0][0])

    def _nearest_node_for_road_name(self, road_name: str) -> int:
        road_name = road_name.strip()
        if not road_name:
            raise ValueError("road_name cannot be empty")

        # 1) Exact match
        if road_name in self.road_name_to_node_idx:
            return self.road_name_to_node_idx[road_name]

        # 2) Fuzzy match against dataset road_name strings.
        # This helps with minor spelling differences, but note: neighborhood/place names
        # like "thirupankundram" may not exist in the dataset road_name field.
        candidates = list(self.road_name_to_node_idx.keys())
        matches = difflib.get_close_matches(road_name, candidates, n=5, cutoff=0.35)

        if matches:
            best = matches[0]
            return self.road_name_to_node_idx[best]

        raise ValueError(
            "Unknown road_name: "
            f"{road_name}. "
            "This dataset routes by `road_name` (road segments), not neighborhood/place names. "
            f"Example accepted format: 'lat,lng' or exact `road_name` from the dataset."
        )

    def _resolve_to_node(self, value: Any) -> int:
        lat, lng, road_name = self._parse_point(value)
        if lat is not None and lng is not None:
            return self._nearest_node_index(lat, lng)
        if isinstance(road_name, str) and road_name:
            return self._nearest_node_for_road_name(road_name)
        raise ValueError("source/destination must include coordinates or a valid road_name")

    def safest_route(self, source: Any, destination: Any, max_path_nodes: int = 250) -> Dict[str, Any]:
        self.ensure_loaded()

        src_idx = self._resolve_to_node(source)
        dst_idx = self._resolve_to_node(destination)

        if src_idx == dst_idx:
            row = self.nodes.iloc[src_idx]
            return {
                "route": [{"lat": float(row["latitude"]), "lng": float(row["longitude"]), "road_name": row["road_name"]}],
                "path_cost": 0.0,
            }

        n = len(self.nodes)
        inf = float("inf")
        dist = [inf] * n
        prev = [-1] * n
        dist[src_idx] = 0.0

        # Dijkstra
        pq: List[Tuple[float, int]] = [(0.0, src_idx)]
        visited = 0
        while pq:
            cur_cost, u = heappop(pq)
            if cur_cost != dist[u]:
                continue
            visited += 1
            if u == dst_idx:
                break

            for v, edge_cost in self.adj[u]:
                nd = cur_cost + edge_cost
                if nd < dist[v]:
                    dist[v] = nd
                    prev[v] = u
                    heappush(pq, (nd, v))

            # Safety cutoff for pathological cases
            if visited > n:
                break

        if dist[dst_idx] == inf:
            return {"route": [], "path_cost": None, "error": "No path found between the selected points"}

        # Reconstruct path
        path_nodes: List[int] = []
        cur = dst_idx
        while cur != -1:
            path_nodes.append(cur)
            if len(path_nodes) > max_path_nodes:
                break
            cur = prev[cur]
        path_nodes.reverse()

        route: List[Dict[str, Any]] = []
        for idx in path_nodes:
            row = self.nodes.iloc[idx]
            route.append(
                {"lat": float(row["latitude"]), "lng": float(row["longitude"]), "road_name": str(row["road_name"])}
            )

        return {"route": route, "path_cost": float(dist[dst_idx])}


ENGINE = SafestPathEngine()


@app.route("/get-route", methods=["POST"])
def get_route() -> Any:
    try:
        payload = request.get_json(force=True, silent=True) or {}
        if "source" not in payload or "destination" not in payload:
            return jsonify({"route": [], "path_cost": None, "error": "Missing `source` or `destination`"}), 400

        result = ENGINE.safest_route(payload["source"], payload["destination"])
        return jsonify(result)
    except Exception as e:
        return jsonify({"route": [], "path_cost": None, "error": str(e)}), 500


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=10000)