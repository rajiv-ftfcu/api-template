%dw 2.0
output application/json
---
{
  appName: p('api.name'),
  appVersion: p('api.version'),
  appStatus: "RUNNING",
  timestamp: now()
}