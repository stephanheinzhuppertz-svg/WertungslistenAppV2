B4A=true
Group=WertungslistenAppV2
ModulesStructureVersion=1
Type=StaticCode
Version=14.2
@EndOfDesignText@
'------------------------------------------------------------------------------
' AppGlobalFunktionen
'
' Zentrale Funktionen und Zustandsdaten der Anwendung.
'
' Dieses Modul enthält alle global genutzten Daten und
' Funktionen, die von mehreren Screens verwendet werden.
'
' Der Zugriff auf die lokale Datenbank erfolgt ausschließlich
' über dieses Modul.
'------------------------------------------------------------------------------

Sub Process_Globals

	Private DBDATEINAME As String = "DBVerein.dat"
	Private DBVEREIN As Map
	
	Private MIDTOKEN As String = ""
	Private MREFRESHTOKEN As String = ""
	Private MPROGOFFLINE As Boolean = False
	Private MINITIALISIERT As Boolean = False
	
	Public URLVERANSTALTUNGEN As String
	Public URLTEILNEHMER As String
	Public URLERGEBNISSE As String
	Public URLTEST As String
	Public URLFDJ As String
	
	' --------------------------------------------------
	' Farben
	' --------------------------------------------------
	Public COLORBLACK As Int = 0xFF000000
	Public COLORGREEN As Int = 0xFF16AA16
	Public COLORBLUE As Int = 0xFF3333FF
	Public COLORORANGE As Int = 0xFFFFCC99
	Public COLORGREY As Int = 0xFF888888
	Public COLORLIGHTGREY As Int = 0xFFEEEEEE
	Public COLORWHITE As Int = 0xFFFFFFFF
	
	' --------------------------------------------------
	' Fonts
	' --------------------------------------------------
	Public FONTAWESOME As Typeface


End Sub

Private Sub Initialisieren

	'Initialisiert die globale Datenverwaltung.
	'Die Initialisierung erfolgt nur einmal.

	If MINITIALISIERT Then Return
	
	FONTAWESOME = Typeface.LoadFromAssets("fa-solid-900.ttf")
	
	LoadTinyDB
	MINITIALISIERT = True

End Sub

'---------------------------------------------------------------------------------------------------------------------------------------------------------
' TinyDB Funktionen
'---------------------------------------------------------------------------------------------------------------------------------------------------------
public Sub LoadTinyDB
	'Lädt die lokale Datenbank.

	If File.Exists(File.DirInternal, DBDATEINAME) Then
		DBVEREIN = File.ReadMap(File.DirInternal, DBDATEINAME)
	Else
		DBVEREIN.Initialize
	End If
	
	If DBVEREIN.ContainsKey("Teilnehmerzahl") = False Then
		DBVEREIN.Put("Teilnehmerzahl", "24")
	End If

End Sub

Public Sub DBGet(Key As String, DefaultValue As Object) As Object

	'Liest einen Wert aus der lokalen Datenbank.

	Initialisieren

	If DBVEREIN.ContainsKey(Key) = False Then Return DefaultValue

	Dim value As Object = DBVEREIN.Get(Key)

	If value Is String Then
		Dim text As String = value

		If text.StartsWith("JSON_MAP:") Then
			Dim jp As JSONParser
			jp.Initialize(text.SubString(9))
			Return jp.NextObject

		Else If text.StartsWith("JSON_LIST:") Then
			Dim jp As JSONParser
			jp.Initialize(text.SubString(10))
			Return jp.NextArray

		End If
	End If

	Return value

End Sub

Public Sub DBPut(Key As String, Value As Object)

	'Speichert einen Wert in der lokalen Datenbank.

	Initialisieren

	If Value Is Map Then
		Dim jg As JSONGenerator
		jg.Initialize(Value)
		DBVEREIN.Put(Key, "JSON_MAP:" & jg.ToString)

	Else If Value Is List Then
		Dim jg As JSONGenerator
		jg.Initialize2(Value)
		DBVEREIN.Put(Key, "JSON_LIST:" & jg.ToString)

	Else
		DBVEREIN.Put(Key, Value)

	End If

	File.WriteMap(File.DirInternal, DBDATEINAME, DBVEREIN)

End Sub

'---------------------------------------------------------------------------------------------------------------------------------------------------------
' IdToken
'---------------------------------------------------------------------------------------------------------------------------------------------------------
Public Sub GetIdToken As String

	'Liefert das aktuelle Firebase-ID-Token.

	Initialisieren

	If MIDTOKEN = "" Then
		MIDTOKEN = DBGet("idToken", "")
	End If

	Return MIDTOKEN

End Sub

Public Sub SetIdToken(Value As String)

	'Speichert das aktuelle Firebase-ID-Token.

	Initialisieren
	MIDTOKEN = Value
	DBPut("idToken", MIDTOKEN)

End Sub
'---------------------------------------------------------------------------------------------------------------------------------------------------------
' RefreshToken
'---------------------------------------------------------------------------------------------------------------------------------------------------------
Public Sub GetRefreshToken As String

	'Liefert das aktuelle Firebase-Refresh-Token.

	Initialisieren

	If MREFRESHTOKEN = "" Then
		MREFRESHTOKEN = DBGet("refreshToken", "")
	End If

	Return MREFRESHTOKEN

End Sub

Public Sub SetRefreshToken(Value As String)

	'Speichert das aktuelle Firebase-Refresh-Token.

	Initialisieren
	MREFRESHTOKEN = Value
	DBPut("refreshToken", MREFRESHTOKEN)

End Sub

'---------------------------------------------------------------------------------------------------------------------------------------------------------
' ProgOffline
'---------------------------------------------------------------------------------------------------------------------------------------------------------
Public Sub GetProgOffline As Boolean

	'Liefert den aktuellen Offline-Status.

	Initialisieren
	Return DBGet("ProgOffline", False)

End Sub

Public Sub SetProgOffline(Value As Boolean)

	'Speichert den aktuellen Offline-Status.

	Initialisieren
	MPROGOFFLINE = Value
	DBPut("ProgOffline", MPROGOFFLINE)

End Sub

'---------------------------------------------------------------------------------------------------------------------------------------------------------
' URL
'---------------------------------------------------------------------------------------------------------------------------------------------------------
Public Sub AktualisiereUrls

	'Erzeugt die Firebase-URLs des aktuell
	'ausgewählten Vereins.

	Dim vereinsid As String = _
        DBGet("VereinsID", "[...]")

	URLTEST = "https://console.firebase.google.com"

	URLVERANSTALTUNGEN = _
        "https://wertungslisten-app-default-rtdb.europe-west1.firebasedatabase.app/Vereine/" & _
        vereinsid & _
        "/Veranstaltungen"

	URLTEILNEHMER = _
        "https://wertungslisten-app-default-rtdb.europe-west1.firebasedatabase.app/Vereine/" & _
        vereinsid & _
        "/Teilnehmer"

	URLERGEBNISSE = _
        "https://wertungslisten-app-default-rtdb.europe-west1.firebasedatabase.app/Vereine/" & _
        vereinsid & _
        "/Ergebnisse"

	URLFDJ = _
        "https://wertungslisten-app-default-rtdb.europe-west1.firebasedatabase.app/Vereine/" & _
        vereinsid & _
        "/Ergebnisse/fdj[xxxx]"

End Sub

'---------------------------------------------------------------------------------------------------------------------------------------------------------
' spezielle EditText funktionen
'---------------------------------------------------------------------------------------------------------------------------------------------------------
Public Sub EditTextEnabled(et As EditText, enabled As Boolean)
	'Blendet den Inhalt einer EditText-Komponente
	'beim Deaktivieren aus und stellt ihn beim
	'Aktivieren wieder her.
	
	et.Enabled = enabled
	
	If enabled Then
		et.TextColor = COLORGREEN
	Else	
		et.TextColor = COLORGREY 
	End If
	
End Sub

'---------------------------------------------------------------------------------------------------------------------------------------------------------
' Allgemeine Hilfsfunktionen
'---------------------------------------------------------------------------------------------------------------------------------------------------------
Public Sub DateUtils_FormatCustom(ticks As Long, pattern As String) As String
	'Formatiert einen DateTime-Wert mit dem
	'übergebenen Datumsformat.

	Dim oldformat As String = DateTime.DateFormat
	DateTime.DateFormat = pattern
	Dim result As String = DateTime.Date(ticks)
	DateTime.DateFormat = oldformat
	
	Return result
End Sub

Public Sub DateUtils_SetDate(Year As Int, Month As Int, Day As Int) As Long
	'Erzeugt aus Jahr, Monat und Tag einen DateTime-Timestamp.

	Dim oldformat As String = DateTime.DateFormat
	DateTime.DateFormat = "yyyy-MM-dd"
	Dim paddedmonth As String = NumberFormat(Month, 2, 0)
	Dim paddedday As String = NumberFormat(Day, 2, 0)
	Dim ticks As Long = DateTime.DateParse(Year & "-" & paddedmonth & "-" & paddedday)
	DateTime.DateFormat = oldformat

	Return ticks
End Sub

Public Sub DateUtils_ParseDate(DateString As String) As Long
	'Wandelt ein Datum im Format dd.MM.yyyy
	'in einen DateTime-Timestamp um.
	
	Dim oldformat As String = DateTime.DateFormat
	DateTime.DateFormat = "dd.MM.yyyy"
	Dim ticks As Long = DateTime.DateParse(DateString)
	DateTime.DateFormat = oldformat

	Return ticks

End Sub

'---------------------------------------------------------------------------------------------------------------------------------------------------------
' 
'---------------------------------------------------------------------------------------------------------------------------------------------------------
