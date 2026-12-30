%dw 2.0
import * from dw::core::Strings

// --- Utility Functions ---
fun truncateMemo(memo) =
  if (isEmpty(memo))
    ""
  else if (/([^\u0000-\u007F]+)/ matches memo)
    if (sizeOf(memo) > 8)
      memo[0 to 4] ++ repeat(".", 8 - sizeOf(memo[0 to 4]))
    else
      memo
  else if (sizeOf(memo) > 25)
    memo[0 to 21] ++ "..."
  else
    memo

fun formatFIName(fiName, orgId, memoHasUnicode) =
  if (["FTD", "FTQ", "FTF"] contains upper(orgId))
    "FTFCU:"
  else if (memoHasUnicode)
    if (sizeOf(fiName) > 5)
      fiName[0 to 4] ++ ":"
    else
      fiName ++ ":"
  else if (sizeOf(fiName) > 20)
    fiName[0 to 16] ++ "..." ++ ":"
  else
    fiName ++ ":"

fun formatSenderName(senderName, memoHasUnicode) =
  if (memoHasUnicode)
    if (sizeOf(senderName) > 10)
      senderName[0 to 6] ++ "..."
    else
      senderName
  else if (sizeOf(senderName) > 35)
    senderName[0 to 31] ++ "..."
  else
    senderName

fun formatAmount(amount) =
  if (isEmpty(log(amount)))
    ""
  else
    (amount replace "\$" with "") as Number as String

fun cleanFixedText(text) =
  text replace "®" with ""

fun truncateFixedText2(text, appName) =
  if (!isEmpty(text) and appName == "OnNewPaymentNotification")
    if (sizeOf(text) > 23)
      text[0 to 22]
    else
      text
  else
    text

// --- Safe Concatenation Helper ---
fun safeConcat(str) =
  if (isEmpty(str) or str == null)
    ""
  else
    str

// --- Function to build SMS body based on AppName ---
fun buildSMSBody(appName, FINameFinal, SenderNameFinal, AmountFinal, FixedTextFinal, FixedText1Final, FixedText2Final, newMemo) =
  if (appName ~= "OnNewPaymentNotification")
    if (!isEmpty(newMemo))
      safeConcat(FINameFinal) ++ " " ++ safeConcat(SenderNameFinal) ++ " " ++ safeConcat(FixedTextFinal) ++ " \$" ++ safeConcat(AmountFinal) ++ " " ++ safeConcat(FixedText1Final) ++ " " ++ safeConcat(newMemo) ++ ". " ++ safeConcat(FixedText2Final) ++ "."
    else
      safeConcat(FINameFinal) ++ " " ++ safeConcat(SenderNameFinal) ++ " " ++ safeConcat(FixedTextFinal) ++ " \$" ++ safeConcat(AmountFinal) ++ " " ++ (safeConcat(FixedText1Final) replace " for" with "") ++ ". " ++ safeConcat(FixedText2Final) ++ "."
  else if (appName ~= "OnNewPaymentRequestNotification")
    safeConcat(FINameFinal) ++ " " ++ safeConcat(FixedTextFinal) ++ " \$" ++ safeConcat(AmountFinal) ++ " " ++ safeConcat(FixedText1Final) ++ " " ++ safeConcat(SenderNameFinal) ++ "."
  else if (appName == "OnPaymentRequestChangeNotification")
    safeConcat(FINameFinal) ++ " " ++ safeConcat(SenderNameFinal) ++ " " ++ safeConcat(FixedTextFinal) ++ " \$" ++ safeConcat(AmountFinal) ++ "."
  else
    ""

// --- Main Function ---
fun buildSMS(varAppName, varOrgName, varResponderName, varMemo, varAmount, varFixedText, varFixedText1, varFixedText2) =
  buildSMSBody(varAppName, formatFIName(varOrgName, varOrgName, /([^\u0000-\u007F]+)/ matches truncateMemo(varMemo)), formatSenderName(varResponderName, /([^\u0000-\u007F]+)/ matches truncateMemo(varMemo)), formatAmount(varAmount), cleanFixedText(varFixedText), cleanFixedText(varFixedText1), truncateFixedText2(varFixedText2, varAppName), truncateMemo(varMemo))
// --- Sample Input ---
