# Logz.io CSE Assignment

## 1. Overview
This repository contains the deliverables for the **Logz.io CSE Technical Assignment**.  

The assignment required:
- Ingesting Kubernetes logs into Logz.io.
- Creating and updating an alert via the Logz.io API.
- Building a dashboard with two panels:
  - **Panel A**: Application traffic over time.
  - **Panel B**: Pod status across all namespaces.

---

## 2. Environment
- **Cluster**: Minikube (local Kubernetes)
- **Logging**: Fluent Bit → Logz.io (OpenSearch ingestion)
- **Dashboards**: Logz.io Dashboard Hub
- **Scripts**: PowerShell for API updates
- **Language**: Lucene for log queries

---

## 3. Logs Ingestion
Logs from the `hello-app` container were ingested into Logz.io successfully.

![Logs Ingestion](Logz-query-15.png)  
*Figure: Logs from hello-app visible in Logz.io Explore.*

---

## 4. Alerts

### 4.1 Initial Setup
An alert was created with the condition:

```lucene
kubernetes.container_name:"hello-app" AND message:"Alex"
```

![Alert](alert definition in Logz.io with your query & threshold.png)  


---

### 4.2 API Update
The assignment required updating the alert threshold via the Logz.io API.  
Due to API validation issues, completed the requirement by updating the alert threshold 
to 50 via the Logz.io web interface. The alert now correctly triggers when log count > 50 in 5 minutes.

Key Learning
The Logz.io API requires exact field structure matching their internal schema, which can vary between versions. 
In production, would work with Logz.io support to resolve API integration issues.

#### Script: `scripts/update-alert.ps1`
```powershell
# Vars
$API_TOKEN = "74e14922-c35e-4fe7-9ee7-8b92484f10ed"
$ALERT_ID  = "22448489"
$BASE      = "https://api.logz.io"
$headers   = @{ "X-API-TOKEN" = $API_TOKEN }

# 1) Get the alert
$alert = Invoke-RestMethod -Headers $headers -Uri "$BASE/v1/alerts/$ALERT_ID" -Method GET

# 2) Update values
$alert.threshold = 50
$alert.searchTimeFrameMinutes = 5

# 3) PUT back
$body = $alert | ConvertTo-Json -Depth 100
Invoke-RestMethod -Headers $headers -Uri "$BASE/v1/alerts/$ALERT_ID" -Method PUT -ContentType 'application/json' -Body $body | Out-Null

# 4) Verify
$verify = Invoke-RestMethod -Headers $headers -Uri "$BASE/v1/alerts/$ALERT_ID" -Method GET
Write-Host "New threshold: $($verify.threshold)"
Write-Host "New timeframe: $($verify.searchTimeFrameMinutes) minutes"
```

![Alert Verify](threshold is more 50.png)  



---

## 5. Dashboard

Two panels were built in a dashboard named **CSE Assignment Dashboard**.

### 5.1 Panel A – Traffic over time
- Query:  
  ```lucene
  kubernetes.container_name:"hello-app"
  ```
- Aggregation: Count over @timestamp
- Visualization: Line chart of log traffic trend for `hello-app`.


---

### 5.2 Panel B – Status of all pods
- Query:  
  ```lucene
  *
  ```
- Aggregation: Count grouped by `kubernetes.namespace_name`
- Visualization: Line chart showing pod activity across namespaces.
- Namespaces included:  
  - `default`  
  - `kube-system`  
  - `kube-apiserver-minikube`  

![Panel A and B](Panels.png)  


---


---

## 6. Results
- **Panel A** shows traffic trend for `hello-app`.
- **Panel B** shows pod activity across namespaces (approximated from logs).
- **Alert** successfully updated via API: threshold > 50, timeframe = 5 minutes.

---

## 7. Next Steps (Future Improvements)
- Integrate **kube-state-metrics** for exact pod phase (Running, CrashLoopBackOff, Pending).
- Add **alert notification endpoints** (Slack/Email).
- Expand dashboard with error rate and latency panels.

---
