%dw 2.0
import * from dw::core::Strings
output application/json

var resultOutput = payload.SubmitRequestResponse.SubmitRequestResult.Output
var responseBase = resultOutput.*Responses.*ResponseBase

---
{	
	"responses": {
		"responseBase": flatten(responseBase map (v,i) ->
            (v.PersonWarnings.*PersonWarningsResponse map (val,ind) ->
            {

			    "errors": if(! isEmpty(v.Errors)) {
                    "error": v.Errors.*Error map ((err, index) -> {
				    "errorMessage": err.ErrorMessage default "",
				    "errorNumber": err.ErrorNumber default "",
				    "oraErrorMessage": err.OraErrorMessage default "",
				    "rtxnExceptionMessage": err.RtxnExceptionMessage default "",
				    "rtxnExceptionNumber": err.RtxnExceptionNumber default ""
			})
            } else v.Errors,
			"requestNumber": v.RequestNumber default "",
			"requestTypeCode": v.RequestTypeCode default "",
			"personNumber":  (if (!isEmpty(responseBase.PersonWarnings..PersonNumber)) (responseBase.PersonWarnings..PersonNumber map $ as Number default "") else  responseBase.PersonWarnings..PersonNumber) default "",
			"wasSuccessful": v.WasSuccessful as Boolean default "",
			"personWarnings": {
          		"personWarningsResponse": [{
                                "effectiveDate": val.EffectiveDate  default "",
                                "flagCode": val.FlagCode  default "",
                                "flagCodeDescription": val.FlagCodeDescription default "",
                                "inactiveDate": val.InactiveDate default "",
                                "noteClassCode": val.NoteClassCode default "",
                                "noteClassCodeDescription": val.NoteClassCodeDescription default "",
                                "noteNumber": val.NoteNumber as Number default "",
                                "noteNumberText": val.NoteNumberText default "",
                                "noteSubClassCode": val.NoteSubClassCode default "",
                                "noteSubClassCodeDescription": val.NoteSubClassCodeDescription default "",
                                "personNumber": (val.PersonNumber default 0) as Number

                            }]
          					
        				}
            }) )
		},
		"userAuthentication": { 
			"errors": payload.SubmitRequestResponse.SubmitRequestResult.Output.UserAuthentication.Errors,
			"wasSuccessful": payload.SubmitRequestResponse.SubmitRequestResult.Output.UserAuthentication.WasSuccessful as String as Boolean default ""	
	}
}
	

