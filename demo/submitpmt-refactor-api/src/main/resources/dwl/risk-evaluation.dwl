%dw 2.0
output application/json
// Saves the CLX risk score in FTCXC
var fromClx = ["zfc_flag", "days_since_profile_update", "token_tenure",
	"rr_unq_senders_1d", "rr_unq_senders_7d", "rr_unq_senders_30d", "rr_unq_senders_90d",
	"rr_rat_cnt3d_7d", "rr_amt_7d", "rr_amt_14d", "rr_amt_min_60d",
	"rr_amt_max_12h", "rr_amt_max_1d", "rr_amt_max_30d",
	"rcomb_avg_trx_14d", "rcomb_rat_avg3d_7d", "rcomb_dsnc_first_pay", "rcomb_cnt_1d"]
var notUsed = ["nl_email_domain_match", "link_tkn_to_recip_acct_7d", "link_tkn_to_recip_acct_3d",
	"link_tkn_to_recip_acct_1d", "zfc_scam_recv_90d", "zfc_ato_3rdpty_recv_90d", "token_org_tenure",
	"token_status_changes_30d", "r_token_flips_1d", "r_token_flips_7d", "r_token_flips_30d_x0020_"]
fun risk(name) = (vars.recipient.riskScores filter ($.key == name))[0].value
---
{
	AlkUserId: vars.requestPayload.AlkUserId,
	RecipientId: "0",
	CustomerId: "0",
	RecipientToken: vars.recipient.normalizedToken,
	(fromClx map ((name) -> { (name): risk(name) })),
	Status: "",
	EFMSTxnId: vars.requestPayload.EFMSContent.TransactionId,
	CXCPmtId: vars.recipient.directoryReference,
	efmsResp: vars.fraudDecision,
	TransactionType: "DEBIT",
	(notUsed map ((name) -> { (name): "NULL" }))
}
