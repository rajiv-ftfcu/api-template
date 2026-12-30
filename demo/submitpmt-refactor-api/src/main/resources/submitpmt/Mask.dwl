%dw 2.0
// Hides member data before it is logged. Every log entry goes through here.
var removed = ["pin", "taxid", "clientid", "clientsecret"]
var lastFourOnly = ["accountno", "accountnumber", "senderaccountno", "requestortoken"]
var hidden = ["firstname", "lastname", "firstorbusinessname", "sendername", "name",
	"recipientfirstname", "recipientlastname", "recipienttoken", "normalizedvalue", "identifier", "token",
	"addresslinetext", "senderaddress", "line", "zip", "zipcode", "senderzip", "subject", "emailmessage", "body", "to", "toaddresses", "memo", "city", "cityname", "sendercity"]

fun plain(key) = lower(key as String) replace /[^a-z]/ with ""
fun lastFour(value) = do {
	var text = value as String default ""
	---
	if (sizeOf(text) > 4) "****" ++ text[-4 to -1] else "****"
}
fun maskValue(key, value) =
	if (value is Object or value is Array) mask(value)
	else if (value == null) null
	else if (removed contains plain(key)) "removed"
	else if (lastFourOnly contains plain(key)) lastFour(value)
	else if (hidden contains plain(key)) "****"
	else value
// Free text, such as an error message: hide email addresses, long numbers and quoted values
fun text(value) = (((value as String default "") splitBy "\n")[0] default "")
	replace /[^ @]+@[^ @]+/ with "****"
	replace /[0-9]{7,}/ with "****"
	replace /"[^"]+"/ with "****"
fun mask(value) = value match {
	case o is Object -> o mapObject ((v, k) -> { (k): maskValue(k, v) })
	case a is Array -> a map ((item) -> mask(item))
	else -> value
}
