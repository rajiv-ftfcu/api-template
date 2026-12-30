%dw 2.0
output application/java
var r = vars.recipient
---
if (r.status != "success") ""
else if (r.acceptanceMode == "auto" and r.canReceiveRealTime == "true") "RealTime"
else if (r.acceptanceMode == "auto" and r.canReceiveRealTime == "false") "Standard"
else if (r.tokenStatus == "restricted") "Restricted"
else "Unknown"
