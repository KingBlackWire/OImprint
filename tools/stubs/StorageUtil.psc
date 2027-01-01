Scriptname StorageUtil Hidden
{Compile-time stub for PapyrusUtil SE. Never package .pex.}

Int Function GetIntValue(Form ObjKey, String KeyName, Int missing = 0) Global Native
Int Function SetIntValue(Form ObjKey, String KeyName, Int value) Global Native
Int Function AdjustIntValue(Form ObjKey, String KeyName, Int amount) Global Native

Float Function GetFloatValue(Form ObjKey, String KeyName, Float missing = 0.0) Global Native
Float Function SetFloatValue(Form ObjKey, String KeyName, Float value) Global Native

String Function GetStringValue(Form ObjKey, String KeyName, String missing = "") Global Native
String Function SetStringValue(Form ObjKey, String KeyName, String value) Global Native

Int Function StringListAdd(Form ObjKey, String KeyName, String value, Bool allowDuplicate = true) Global Native
Int Function StringListCount(Form ObjKey, String KeyName) Global Native
String Function StringListGet(Form ObjKey, String KeyName, Int index) Global Native
Bool Function StringListRemoveAt(Form ObjKey, String KeyName, Int index) Global Native

Int Function FormListAdd(Form ObjKey, String KeyName, Form value, Bool allowDuplicate = true) Global Native
Int Function FormListCount(Form ObjKey, String KeyName) Global Native
Form Function FormListGet(Form ObjKey, String KeyName, Int index) Global Native

Int Function ClearAllObjPrefix(Form ObjKey, String PrefixKey) Global Native
