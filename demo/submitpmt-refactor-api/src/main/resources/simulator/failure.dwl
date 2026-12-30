%dw 2.0
output application/java
// Which call should fail in this scenario, and how
var s = vars.scenario
var o = vars.operation
---
if (s == "FTCXC_DOWN" and o == "FTCXC Customer/GetByALKMemberId") "FTCXC_ERROR"
else if ((s contains "RTXN_DOWN") and o == "FTCXC Payment/UpdateRTXN") "FTCXC_ERROR"
else if (s == "DNA_400" and o == "DNA PlaceHold") "DNA_400"
else if ((s contains "CLX_TIMEOUT") and (o startsWith "CLX AddPayment")) "CLX_TIMEOUT"
else if (s == "EFMS_DOWN" and o == "EFMS Payments") "EFMS_DOWN"
else if ((s contains "EMAIL_DOWN") and o == "EMAIL email") "EMAIL_DOWN"
else ""
