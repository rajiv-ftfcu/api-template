%dw 2.0
import * from dw::core::Strings
output application/json
fun camelz(value) = 
	if (typeOf(value) ~= 'Array') 
    	( value map (
        	$ mapObject ((val1, key1, index1) -> 
            	(camelize(key1)): camelz(val1)
            	)
        	)
         )
    else if (typeOf(value) ~= 'Object')
    value mapObject (
        (camelize($$)): camelz($)
    	) 
	else value default ""

var resultOutput = payload.SubmitRequestResponse.SubmitRequestResult.Output
var responseBase = resultOutput.Responses.ResponseBase

---
{	
	"responses": {
		"responseBase": [{
			"errors": if(! isEmpty(responseBase.Errors)) {
                "error": responseBase.Errors.*Error map ((err, index) -> {
				"errorMessage": err.ErrorMessage default "",
				"errorNumber": err.ErrorNumber default "",
				"oraErrorMessage": err.OraErrorMessage default "",
				"rtxnExceptionMessage": err.RtxnExceptionMessage default "",
				"rtxnExceptionNumber": err.RtxnExceptionNumber default ""
			})
            } else responseBase.Errors,
			"requestNumber": responseBase.RequestNumber default "",
			"requestTypeCode": responseBase.RequestTypeCode default "",
			"wasSuccessful": responseBase.WasSuccessful as Boolean default "",
			"persons": {
          		"person": responseBase.Persons.*Person map (v,i)->
           						 {
							          "taxId": v.TaxId default "",
							          "suffix": v.Suffix default "",
							          "firstName": v.FirstName default "",
							          "lastName":v.LastName default "",
							          "middleInitial": v.MiddleInitial default "",
							          "middleName": v.MiddleName default "",
							          "personNumber": (v.PersonNumber as Number) default "",
							          "memberNumber": (v.MemberNumber as Number) default "",			
							          "isValid": v.IsValid as Boolean default "",
							          "dateofBirth": v.DateofBirth default "",
							          "customerKeyWord": v.CustomerKeyWord default "",
							          "customerTypeDescription": v.CustomerTypeDescription default "",							          
							          "customerTypeCode":v.CustomerTypeCode default "",
						          	  "addresses": if (!isEmpty(v.Addresses.*PersOrgAddress))(
                                            "persOrgAddress": (v.Addresses.*PersOrgAddress map (pav,pai)->
                                               { "addressLines": if (!isEmpty(pav.AddressLines.*PersOrgAddressLine))
                                                    ({
                                                        ("persOrgAddressLine" :
                                                         pav.AddressLines.*PersOrgAddressLine map (p,q) ->
                                                        {
                                                            "addressLineNumber" : (p.AddressLineNumber as Number) default "",
                                                            "addressLineText": p.AddressLineText default "",
                                                            "addressLineTypeCode": p.AddressLineTypeCode default ""
                                                        })
                                                    })else null,
                                                    "addressNumber": (pav.AddressNumber as Number) default "",
                                                    "addressUseCode": pav.AddressUseCode default "",
                                                    "censusTractNumber": pav.CensusTractNumber default "",
                                                    "cityName": pav.CityName default "",
                                                    "countryCode": pav.CountryCode default "",
                                                    "countrySubdivisionCode": pav.CountrySubdivisionCode default "",
                                                    "isElectronic": pav.IsElectronic as Boolean default "",
                                                    "mailCode": pav.MailCode default "",
                                                    "smsaNumber": pav.SMSANumber default "",
                                                    "seasonalAddress": if (!isEmpty(pav.SeasonalAddress)) camelz(pav.SeasonalAddress)  else pav.SeasonalAddress  ,
                                                    "stateCode": pav.StateCode default "",
                                                    "zipCode": pav.ZipCode default "",
                                                    "zipSuffix": pav.ZipSuffix default ""                          
                                               }   
                                            )
                                        ) else null,
                                        
							          "electronicAddresses": if (!isEmpty(v.ElectronicAddresses.*PersOrgElectronicAddress)) (
                                          "persOrgElectronicAddress": (v.ElectronicAddresses.*PersOrgElectronicAddress map (ev,ei)->
                                            {
                                                "addressNumber": (ev.AddressNumber as Number) default "",
                                                "addressUseCode": ev.AddressUseCode default "",
                                                "electronicAddressLines": if (!isEmpty(ev.ElectronicAddressLines.*PersOrgElectronicAddressLine)) ({
                                                    "persOrgElectronicAddressLine": (ev.ElectronicAddressLines.*PersOrgElectronicAddressLine map (x,y) ->
                                                        {
                                                            "addressLineNumber": (x.AddressLineNumber as Number) default "",
                                                            "addressLineText": x.AddressLineText default "",
                                                            "addressLineTypeCode": x.AddressLineTypeCode default ""
                                                        }
                                                    )
                                                })else null ,
                                                "isElectronic": ev.IsElectronic as Boolean default ""
                                            }
                                      )
                                      ) else null,                                      
							          "organizations": if (!isEmpty(v.Organizations.*PersonOrganization)) (
                                          "personOrganization": v.Organizations.*PersonOrganization map (m,n) ->{
                                              "memberNumber": (m.MemberNumber as Number) default "",
                                              "organizationName": m.OrganizationName default "",
                                              "organizationNumber": m.OrganizationNumber as Number default "",
                                              "organizationTypeCode": m.OrganizationTypeCode default "",
                                              "organizationTypeDescription": m.OrganizationTypeDescription default "",
                                              "addresses": if (!isEmpty(m.Addresses.*PersOrgAddress))(
                                                    "persOrgAddress": (m.Addresses.*PersOrgAddress map (pav,pai) ->
                                                    { "addressLines": if (!isEmpty(pav.AddressLines.*PersOrgAddressLine))
                                                            ({
                                                                "persOrgAddressLine" : 
                                                                (pav.AddressLines.*PersOrgAddressLine map (p,q) ->
                                                                {
                                                                    "addressLineNumber" : (p.AddressLineNumber as Number) default "",
                                                                    "addressLineText": p.AddressLineText default "",
                                                                    "addressLineTypeCode": p.AddressLineTypeCode default ""
                                                                }), 
                                                           
                                                            "addressNumber": (pav.AddressNumber as Number) default "",
                                                            "addressUseCode": pav.AddressUseCode default "",
                                                            "censusTractNumber": pav.CensusTractNumber default "",
                                                            "cityName": pav.CityName default "",
                                                            "countryCode": pav.CountryCode default "",
                                                            "countrySubdivisionCode": pav.CountrySubdivisionCode default "",
                                                            "isElectronic": pav.IsElectronic as Boolean default "",
                                                            "mailCode": pav.MailCode default "",
                                                            "smsaNumber": pav.SMSANumber default "",
                                                            "seasonalAddress": if (!isEmpty(pav.SeasonalAddress)) camelz(pav.SeasonalAddress)  else pav.SeasonalAddress,
                                                            "stateCode": pav.StateCode default "",
                                                            "zipCode": pav.ZipCode default "",
                                                            "zipSuffix": pav.ZipSuffix default ""
															 }) else null
                                                    }   
                                                    )
                                                ) else null,
                                              "phones": (
                                                if (!isEmpty(m.Phones.*Phone) ) 
                                                	("phone": ( (m.Phones.*Phone map (j,k) -> 
                                                	{
                                                		
                                                		"areaCode": j.AreaCode default "",
                                                		"countryCode": j.CountryCode default "",
                                                		"exchange": j.Exchange default "",
                                                		"extension": j.Extension default "",
                                                		"number": j.Number default "",
                                                		"foreignPhoneNumber": j.ForeignPhoneNumber default "", 
                                                		"phoneSequenceNumber": j.PhoneSequenceNumber default "",
                                                		"phoneCode": j.PhoneCode default "",
                                                		"shouldUpdate": j.ShouldUpdate as Boolean default "",
                                                		"usageCode" : j.UsageCode default ""	 
                                                	}
                                                	
                                                ) ) ) 
                                              else null   
                                      			)	
                                          }
                                      ) else null,
                                        
							          "phones": (
                                           if (!isEmpty(v.Phones.*Phone) ) 
                                           ("phone": ( (v.Phones.*Phone map (j,k) -> 
                                           	{        		
	                                                	"areaCode": j.AreaCode default "",
                                                		"countryCode": j.CountryCode default "",
                                                		"exchange": j.Exchange default "",
                                                		"extension": j.Extension default "",
                                                		"number": j.Number default "",
                                                		"foreignPhoneNumber": j.ForeignPhoneNumber default "", 
                                                		"phoneSequenceNumber": j.PhoneSequenceNumber default "",
                                                		"phoneCode": j.PhoneCode default "",
                                                		"shouldUpdate": j.ShouldUpdate as Boolean default "",
                                                		"usageCode" : j.UsageCode default ""
                                                }
                                           ) ) )
                                          else null
                                          )
                                      							          
							       }
          					
        				}
            }]
		},
		"userAuthentication": { 
			"errors": payload.SubmitRequestResponse.SubmitRequestResult.Output.UserAuthentication.Errors,
			"wasSuccessful": payload.SubmitRequestResponse.SubmitRequestResult.Output.UserAuthentication.WasSuccessful as String as Boolean default ""	
	}
}