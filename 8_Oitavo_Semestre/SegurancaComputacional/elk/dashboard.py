#!/usr/bin/env python3
"""Cria no Kibana a dashboard "Lab ELK - Visão Geral" (painéis Lens) via API de saved objects."""
import base64, json, urllib.request

KIBANA = "http://localhost:5601"
AUTH = base64.b64encode(b"elastic:ElasticLab2026").decode()


def call(method, path, body=None):
    req = urllib.request.Request(KIBANA + path, method=method,
                                 data=json.dumps(body).encode() if body else None,
                                 headers={"Authorization": "Basic " + AUTH, "kbn-xsrf": "true",
                                          "Content-Type": "application/json"})
    with urllib.request.urlopen(req) as r:
        return json.load(r)


COUNT = {"label": "Quantidade", "customLabel": True, "dataType": "number", "operationType": "count", "isBucketed": False,
         "scale": "ratio", "sourceField": "___records___", "params": {"emptyAsNull": True}}
DATE = {"label": "@timestamp", "dataType": "date", "operationType": "date_histogram", "sourceField": "@timestamp",
        "isBucketed": True, "scale": "interval",
        "params": {"interval": "auto", "includeEmptyRows": True, "dropPartials": False}}


def terms(field, label, size=5, dtype="string"):
    return {"label": label, "customLabel": True, "dataType": dtype, "operationType": "terms", "sourceField": field, "isBucketed": True,
            "scale": "ordinal", "params": {"size": size, "orderBy": {"type": "column", "columnId": "c_count"},
                                           "orderDirection": "desc", "otherBucket": True, "missingBucket": False,
                                           "parentFormat": {"id": "terms"}}}


def avg(field, label):
    return {"label": label, "customLabel": True, "dataType": "number", "operationType": "average", "sourceField": field,
            "isBucketed": False, "scale": "ratio", "params": {"format": {"id": "percent", "params": {"decimals": 1}}}}


def lens(oid, title, vtype, index, columns, vis, query=""):
    return {"id": oid, "attributes": {
        "title": title, "visualizationType": vtype,
        "state": {"datasourceStates": {"formBased": {"layers": {"l1": {
            "columns": columns, "columnOrder": list(columns), "incompleteColumns": {}}}}},
            "visualization": vis, "query": {"query": query, "language": "kuery"}, "filters": [],
            "adHocDataViews": {}, "internalReferences": []}},
        "references": [{"type": "index-pattern", "id": index, "name": "indexpattern-datasource-layer-l1"}]}


def xy(series="bar_stacked", split=True, y="c_count"):
    layer = {"layerId": "l1", "layerType": "data", "seriesType": series, "xAccessor": "c_date", "accessors": [y]}
    if split:
        layer["splitAccessor"] = "c_terms"
    return {"legend": {"isVisible": True, "position": "right"}, "preferredSeriesType": series, "layers": [layer]}


# exclui o polling do próprio Metricbeat em /server-status
APACHE = 'event.dataset : "apache.access" and not url.original : /server-status*'
panels = [
    # (objeto lens, largura, altura)
    (lens("lab-total-req", "Total de requisições HTTP (Apache)", "lnsMetric", "filebeat-*", {"c_count": COUNT},
          {"layerId": "l1", "layerType": "data", "metricAccessor": "c_count"}, APACHE), 12, 8),
    (lens("lab-erros-404", "Requisições com erro (status >= 400)", "lnsMetric", "filebeat-*", {"c_count": COUNT},
          {"layerId": "l1", "layerType": "data", "metricAccessor": "c_count"},
          APACHE + " and http.response.status_code >= 400"), 12, 8),
    (lens("lab-eventos-dataset", "Eventos de log por origem", "lnsPie", "filebeat-*",
          {"c_terms": terms("event.dataset", "Origem", 10), "c_count": COUNT},
          {"shape": "donut", "layers": [{"layerId": "l1", "layerType": "data", "primaryGroups": ["c_terms"],
                                         "metrics": ["c_count"], "numberDisplay": "percent",
                                         "categoryDisplay": "default", "legendDisplay": "default"}]}), 24, 8),
    (lens("lab-status-tempo", "Requisições por código HTTP ao longo do tempo", "lnsXY", "filebeat-*",
          {"c_date": DATE, "c_terms": terms("http.response.status_code", "Status HTTP", 5, "number"),
           "c_count": COUNT}, xy(), APACHE), 24, 12),
    (lens("lab-top-urls", "Páginas mais acessadas", "lnsDatatable", "filebeat-*",
          {"c_terms": terms("url.original", "URL", 10), "c_count": COUNT},
          {"layerId": "l1", "layerType": "data", "columns": [{"columnId": "c_terms"}, {"columnId": "c_count"}]},
          APACHE), 24, 12),
    (lens("lab-cpu", "CPU da VM3 (web) %", "lnsXY", "metricbeat-*",
          {"c_date": DATE, "c_avg": avg("system.cpu.total.norm.pct", "CPU %")},
          xy("line", split=False, y="c_avg"), 'metricset.name : "cpu"'), 24, 12),
    (lens("lab-mem", "Memória da VM3 (web) %", "lnsXY", "metricbeat-*",
          {"c_date": DATE, "c_avg": avg("system.memory.actual.used.pct", "Memória %")},
          xy("area", split=False, y="c_avg"), 'metricset.name : "memory"'), 24, 12),
    (lens("lab-user-agents", "User-Agents (inclui sqlmap = possível ataque)", "lnsDatatable", "filebeat-*",
          {"c_terms": terms("user_agent.original", "User-Agent", 10), "c_count": COUNT},
          {"layerId": "l1", "layerType": "data", "columns": [{"columnId": "c_terms"}, {"columnId": "c_count"}]},
          APACHE), 24, 12),
]

panels_json, refs, x, y, row_h = [], [], 0, 0, 0
for i, (obj, w, h) in enumerate(panels):
    call("POST", f"/api/saved_objects/lens/{obj['id']}?overwrite=true",
         {"attributes": obj["attributes"], "references": obj["references"]})
    if x + w > 48:
        x, y, row_h = 0, y + row_h, 0
    pid = f"p{i}"
    panels_json.append({"type": "lens", "panelIndex": pid, "embeddableConfig": {}, "panelRefName": f"panel_{pid}",
                        "gridData": {"x": x, "y": y, "w": w, "h": h, "i": pid}})
    refs.append({"name": f"{pid}:panel_{pid}", "type": "lens", "id": obj["id"]})
    x, row_h = x + w, max(row_h, h)

call("POST", "/api/saved_objects/dashboard/lab-elk-visao-geral?overwrite=true", {
    "attributes": {
        "title": "Lab ELK - Visão Geral",
        "description": "Logs (Filebeat) e métricas (Metricbeat) da VM3: Apache + MySQL",
        "panelsJSON": json.dumps(panels_json),
        "optionsJSON": json.dumps({"useMargins": True, "syncColors": False, "hidePanelTitles": False}),
        "timeRestore": True, "timeFrom": "now-30m", "timeTo": "now",
        "refreshInterval": {"pause": False, "value": 10000},
        "kibanaSavedObjectMeta": {"searchSourceJSON": json.dumps({"query": {"query": "", "language": "kuery"},
                                                                  "filter": []})}},
    "references": refs})
print("Dashboard criada:", KIBANA + "/app/dashboards#/view/lab-elk-visao-geral")
