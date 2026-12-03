B4A=true
Group=WertungslistenAppV2
ModulesStructureVersion=1
Type=Class
Version=12.8
@EndOfDesignText@
' B4XPage: Settings (konvertiert aus Settings.scm & Settings.bky)
' Benötigte Bibliotheken: B4XPages, XUI, OkHttpUtils2, JSON, Phone, JavaObject

Sub Class_Globals

	Private Root As B4XView
	Private xui As XUI

	' --------------------------------------------------
	' Statusdaten
	' --------------------------------------------------
	Private DBDATENTYP As String = ""
	Private DOCHANGE As Boolean = True

	Private VERANSTALTUNGEN As Map 'Veranstaltungsdaten aus Firebase
	Private TEILNEHMER As Map      'Teilnehmerdaten aus Firebase 

	' --------------------------------------------------
	' Veranstaltungsverwaltung
	' --------------------------------------------------
	Private VERANSTALTUNG_ID As String = "v0"
	Private VERANSTALTUNG_NEU_ID As String = "v1"
	Private VERANSTALTUNG_LST_ID As String = ""

	Private TEILNEHMER_ID As String = "t0"
	Private TEILNEHMER_NEU_ID As String = "t1"
	Private TEILNEHMER_LST_ID As String = ""
	
	Private VERANSTALTUNGSINDEX As Map  'Veranstaltungsliste für die ListView
	Private TEILNEHMERINDEX As Map      'Teilnehmerliste für die ListView

	' --------------------------------------------------
	' UI-Komponenten
	' --------------------------------------------------
	Private lblVerein As Label
	Private lblVeranstaltung As Label
	Private lblDatum As Label
	Private lblClosed As Label

	Private dprDatum As Button
	Private btnAuswahl As Button

	Private tbxVeranstaltung As EditText
	Private tbxAnzahl As EditText

	Private btnVerstgDelete As Button
	Private btnVerstgSpeichern As Button

	Private svMain As ScrollView

	Private lstVeranstaltungen As CustomListView
	Private lstTeilnehmer As CustomListView

	Private tbxTeilnehmer As EditText

	Private btnTLNDelete As Button
	Private btnTLNSpeichern As Button

	Private pnlVstng As Panel
	Private pnlTeilnehmer As Panel

	' --------------------------------------------------
	' Nicht sichtbare Komponenten
	' --------------------------------------------------
	Private SCREENOFF As Timer

	' --------------------------------------------------
	' Lokale Datenhaltung
	' --------------------------------------------------
	Private AKTUELLEWEBURL As String = ""

	' --------------------------------------------------
	' DatePicker
	' --------------------------------------------------
	Private DPRYEAR As Int
	Private DPRMONTH As Int
	Private DPRDAY As Int

	' --------------------------------------------------
	' Layout-Hilfswerte
	' --------------------------------------------------
	Private DEFAULTVERANSTALTUNGSLISTENHOEHE As Int
	Private DEFAULTTEILNEHMERLISTENHOEHE As Int

	' --------------------------------------------------
	'Temporäre Datenträger für Sortier- und Anzeigezwecke.
	' --------------------------------------------------
	Type PersonItem (Name As String, ID As String)
	Type VeranstaltungsItem (ID As String, Name As String, Datum As String, SortDatum As Long, InnerMap As Map)

End Sub

Public Sub Initialize

	'Initialisiert die Datenstrukturen und Standardwerte der Settings-Seite.
	Log("Settings-Initialize")

	VERANSTALTUNGEN.Initialize
	VERANSTALTUNGSINDEX.Initialize

	TEILNEHMER.Initialize
	TEILNEHMERINDEX.Initialize

	SCREENOFF.Initialize("SCREENOFF", 300000)

	DPRYEAR = DateTime.GetYear(DateTime.Now)
	DPRMONTH = DateTime.GetMonth(DateTime.Now)
	DPRDAY = DateTime.GetDayOfMonth(DateTime.Now)

End Sub

Private Sub B4XPage_Created(Root1 As B4XView)

    'Erzeugt die Seite, lädt die Layouts und speichert die Standardgrößen
    'der beiden CustomListViews für spätere Layoutanpassungen.
	Log("Settings-B4XPage_Created")

    Root = Root1

    Root.LoadLayout("Settings")
    svMain.Panel.LoadLayout("SettingsContent")

    DEFAULTVERANSTALTUNGSLISTENHOEHE = lstVeranstaltungen.AsView.Height
    DEFAULTTEILNEHMERLISTENHOEHE = lstTeilnehmer.AsView.Height

	UpdateLayout

End Sub

Private Sub B4XPage_Appear

    'Stellt den ursprünglichen Initialisierungsablauf
    'des Settings-Screens wieder her.
	Log("Settings-B4XPage_Appear")

	VERANSTALTUNG_ID = AppGlobalFunktionen.DBGet("VeranstaltungID", "v0")

    disableVSTNG
    disableTLN

    setzeHeaderfromDB
	AppGlobalFunktionen.AktualisiereUrls

    If VERANSTALTUNG_ID = "v0" Then
		AppGlobalFunktionen.DBPut("VeranstaltungDatum", "")
    End If

	Log("TOKEN = " & AppGlobalFunktionen.GetIdToken)
	If AppGlobalFunktionen.GetIdToken = "" Then
        CloseSettings
        Return
    End If

    holeVeranstaltungen

    startTimer

End Sub

Private Sub B4XPage_CloseRequest As ResumableSub

	'Stoppt den Bildschirmschoner-Timer und sichert den aktuellen Status
	'bevor die Seite geschlossen wird.
	Log("Settings-B4XPage_CloseRequest")

	SCREENOFF.Enabled = False

	Return True

End Sub

Private Sub CloseSettings
	'Beendet die Settings-Seite und übernimmt den aktuellen Status
	'in die MainPage.
	Log("Settings-CloseSettings")

	SCREENOFF.Enabled = False
	'B4XPages.ClosePage(Me)

End Sub
'---------------------------------------------------------------------------------------------------------------------------------------------------------
' Allgemeine Hilfsfunktionen
'---------------------------------------------------------------------------------------------------------------------------------------------------------
'Private Sub HideKeyboard
'	'Blendet die Bildschirmtastatur aus.
'	Log("Settings-HideKeyboard")
'
'	Dim phone As Phone
'	phone.HideKeyboard(B4XPages.GetNativeParent(Me))
'End Sub

Private Sub UpdateLayout
	'Passt die Höhen der Listen und die Positionen
	'der nachfolgenden Bereiche dynamisch an.
	Log("Settings-UpdateLayout")

	Dim veranstaltungshoehe As Int = lstVeranstaltungen.sv.ScrollViewContentHeight
	veranstaltungshoehe = Max(veranstaltungshoehe, DEFAULTVERANSTALTUNGSLISTENHOEHE)

	lstVeranstaltungen.AsView.Height = veranstaltungshoehe
	lstVeranstaltungen.Base_Resize(lstVeranstaltungen.AsView.Width, veranstaltungshoehe)

	Dim neueroberrand As Int = lstVeranstaltungen.AsView.Top + lstVeranstaltungen.AsView.Height + 5dip
	Dim verschiebung As Int = neueroberrand - pnlTeilnehmer.Top

	pnlTeilnehmer.Top = neueroberrand
	lstTeilnehmer.AsView.Top = lstTeilnehmer.AsView.Top + verschiebung

	Dim teilnehmerhoehe As Int = lstTeilnehmer.sv.ScrollViewContentHeight
	teilnehmerhoehe = Max(teilnehmerhoehe, DEFAULTTEILNEHMERLISTENHOEHE)

	lstTeilnehmer.AsView.Height = teilnehmerhoehe
	lstTeilnehmer.Base_Resize(lstTeilnehmer.AsView.Width, teilnehmerhoehe)

	svMain.Panel.Height = lstTeilnehmer.AsView.Top + lstTeilnehmer.AsView.Height + 20dip

End Sub

Private Sub startTimer
	'Startet den Inaktivitäts-Timer neu.
	Log("Settings-startTimer")

	SCREENOFF.Enabled = False
	SCREENOFF.Interval = 1000 * 300
	SCREENOFF.Enabled = True

End Sub

Private Sub SCREENOFF_Tick
	'Öffnet nach Ablauf der Inaktivitätszeit
	'den Bildschirmschoner.
	Log("Settings-SCREENOFF_Tick")

	SCREENOFF.Enabled = False
	B4XPages.ShowPage("ScreenSaver")

End Sub

'---------------------------------------------------------------------------------------------------------------------------------------------------------
' Header / Allgemeine UI
'---------------------------------------------------------------------------------------------------------------------------------------------------------
Private Sub setzeHeaderfromDB
	'Übernimmt die aktuell gespeicherten Vereins- und
	'Veranstaltungsdaten in den Kopfbereich der Seite.
	Log("Settings-setzeHeaderfromDB")

	lblVerein.Text = AppGlobalFunktionen.DBGet("Bezeichnung", "- nicht gesetzt -")
	lblVeranstaltung.Text = AppGlobalFunktionen.DBGet("VeranstaltungName", "- nicht gesetzt -")
	lblDatum.Text = AppGlobalFunktionen.DBGet("VeranstaltungDatum", "- nicht gesetzt -")
	
	Log("DB-VeranstaltungID:     " & AppGlobalFunktionen.DBGet("VeranstaltungID","-.-"))
	Log("   VeranstaltungID:     " & VERANSTALTUNG_ID)
	Log("DB-VeranstaltungName:   " & AppGlobalFunktionen.DBGet("VeranstaltungName","-.-"))
	Log("   VeranstaltungName:   " & AppGlobalFunktionen.EditTextGetValue(tbxVeranstaltung))
	Log("DB-VeranstaltungDatum:  " & AppGlobalFunktionen.DBGet("VeranstaltungDatum","0"))
	Log("   VeranstaltungDatum:  " & dprDatum.Text)
	Log("DB-VeranstaltungAnzahl: " & AppGlobalFunktionen.DBGet("VeranstaltungAnzahl","0"))
	Log("   VeranstaltungAnzahl: " & AppGlobalFunktionen.EditTextGetValue(tbxAnzahl))

End Sub

Private Sub setzeOffline
	'Schaltet die Anwendung nach einem Verbindungsfehler
	'in den Offline-Modus.
	Log("Settings-setzeOffline")

	AppGlobalFunktionen.SetProgOffline(True)

	Msgbox2Async( _
        "Die Datenbank ist nicht mehr erreichbar. Das Programm arbeitet nun offline. Es ist jetzt nur die zuletzt verwendete Wertungsliste verfügbar. Änderungen in den Einstellungen können nicht übernommen werden.", _
        "Internet-Verbindung nicht möglich!", _
        "Einstellungen schließen.", _
        "", "", Null, False)

	Wait For Msgbox_Result(res As Int)

	If res = DialogResponse.POSITIVE Then
		CloseSettings
	End If

End Sub

'---------------------------------------------------------------------------------------------------------------------------------------------------------
' Veranstaltungsbereich
'---------------------------------------------------------------------------------------------------------------------------------------------------------
Private Sub disableVSTNG
	'Sperrt die Bearbeitung einer Veranstaltung.
	Log("Settings-disableVSTNG")

	dprDatum.Enabled = False
	dprDatum.TextColor = AppGlobalFunktionen.COLORGREY

	btnVerstgDelete.Enabled = False
	btnVerstgDelete.TextColor = AppGlobalFunktionen.COLORGREY

	btnVerstgSpeichern.Enabled = False
	btnVerstgSpeichern.TextColor = AppGlobalFunktionen.COLORGREY

	AppGlobalFunktionen.EditTextEnabled(tbxVeranstaltung, False)
	AppGlobalFunktionen.EditTextEnabled(tbxAnzahl, False)

	btnAuswahl.Enabled = False
	btnAuswahl.TextColor = AppGlobalFunktionen.COLORGREY

End Sub

Private Sub enableVSTNG
	'Aktiviert die Bearbeitung einer Veranstaltung.
	Log("Settings-enableVSTNG")

	dprDatum.Enabled = True
	dprDatum.TextColor = AppGlobalFunktionen.COLORGREEN

	btnVerstgDelete.Enabled = True
	btnVerstgDelete.TextColor = AppGlobalFunktionen.COLORGREEN

	btnVerstgSpeichern.Enabled = False
	btnVerstgSpeichern.TextColor = AppGlobalFunktionen.COLORGREY

	AppGlobalFunktionen.EditTextEnabled(tbxVeranstaltung, True)
	AppGlobalFunktionen.EditTextEnabled(tbxAnzahl, True)

	btnAuswahl.Enabled = False
	btnAuswahl.TextColor = AppGlobalFunktionen.COLORGREY

End Sub

Private Sub holeVeranstaltungen
	'Lädt die Veranstaltungen des aktuell ausgewählten Vereins.
	Log("Settings-holeVeranstaltungen")

	DBDATENTYP = "Veranstaltungen"
	AKTUELLEWEBURL = AppGlobalFunktionen.URLVERANSTALTUNGEN & ".json?auth=" & AppGlobalFunktionen.GetIdToken
	ExecuteHttp("GET", AKTUELLEWEBURL, "")

End Sub

Private Sub ErzeugeVeranstaltungsliste(response As String)
	'Erzeugt die Anzeige der Veranstaltungsliste und
	'ermittelt die nächste freie Veranstaltungs-ID.
	Log("Settings-ErzeugeVeranstaltungsliste")
	Log("response: " & response)

	'--------------------------------------------------
	' Veranstaltungsliste vorbereiten
	'--------------------------------------------------
	lstVeranstaltungen.Clear
	VERANSTALTUNGSINDEX.Clear
	VERANSTALTUNGEN.Initialize

	Dim bs As JavaObject
	bs.InitializeNewInstance("java.util.BitSet", Array(1))

	'--------------------------------------------------
	' Kopfzeile
	'--------------------------------------------------
	Dim panel As B4XView

	panel = CreateVeranstaltungRow("Datum", "Bezeichnung")
	lstVeranstaltungen.Add(panel, 0)

	Dim pnlrow As Panel = panel.GetView(0)

	Dim lblDatum As Label = pnlrow.GetView(0)
	lblDatum.Color = AppGlobalFunktionen.COLORGREEN
	lblDatum.TextColor = 0xFFFFFFFF
	lblDatum.Typeface = Typeface.DEFAULT_BOLD

	Dim lblVeranstaltung As Label = pnlrow.GetView(1)
	lblVeranstaltung.Color = AppGlobalFunktionen.COLORGREEN
	lblVeranstaltung.TextColor = 0xFFFFFFFF
	lblVeranstaltung.Gravity = Gravity.CENTER_HORIZONTAL + Gravity.CENTER_VERTICAL
	lblVeranstaltung.Padding = Array As Int(5dip, 5dip, 5dip, 5dip)
	lblVeranstaltung.Typeface = Typeface.DEFAULT_BOLD

	'--------------------------------------------------
	' Veranstaltungsdaten einlesen
	'--------------------------------------------------
	If response <> "" And response <> "null" Then
		Dim jp As JSONParser
		jp.Initialize(response)

		Dim rootMap As Map = jp.NextObject

		Dim veranstaltungsliste As List
		veranstaltungsliste.Initialize

		For Each key As String In rootMap.Keys
			Dim innerMap As Map = rootMap.Get(key)

			Dim item As VeranstaltungsItem
			item.Initialize
			item.ID = key
			item.Name = innerMap.Get("Name")
			item.Datum = innerMap.Get("Datum")
			
			If item.Datum <> "" Then
			item.SortDatum = AppGlobalFunktionen.DateUtils_ParseDate(item.Datum)
			Else
				item.SortDatum = 0
			End If
			
			item.InnerMap = innerMap

			veranstaltungsliste.Add(item)
		Next

		'--------------------------------------------------
		' Nach Datum sortieren
		'--------------------------------------------------
		veranstaltungsliste.SortType("SortDatum", True)

		'--------------------------------------------------
		' Veranstaltungen übernehmen
		'--------------------------------------------------
		bs.InitializeNewInstance("java.util.BitSet", Array(veranstaltungsliste.Size + 1))

		For Each item As VeranstaltungsItem In veranstaltungsliste
			Dim id As Int = item.ID.Replace("v", "")
			bs.RunMethod("set", Array(id))
			'VERANSTALTUNGEN.Put(item.ID, CreateMap("Datum": item.Datum, "Name": item.Name, "Teilnehmerzahl": item.Teilnehmerzahl, "Status": item.Status))
			VERANSTALTUNGEN.Put(item.ID,item.InnerMap)
			
			lstVeranstaltungen.Add(CreateVeranstaltungRow(item.Datum, item.Name),item.ID)
			VERANSTALTUNGSINDEX.Put( item.ID, lstVeranstaltungen.Size - 1)
		Next
		
	End If

	'--------------------------------------------------
	' Nächste freie Veranstaltungs-ID ermitteln
	'--------------------------------------------------
	Dim freieid As Int = bs.RunMethod("nextClearBit", Array(1))
	VERANSTALTUNG_NEU_ID = "v" & freieid

	Log("VERANSTALTUNG_NEU_ID: " & VERANSTALTUNG_NEU_ID)

	'--------------------------------------------------
	' Aktuelle Auswahl markieren
	'--------------------------------------------------
	If VERANSTALTUNGEN.Size = 0 Then
		VERANSTALTUNG_ID = "v0"
		VERANSTALTUNG_NEU_ID = "v1"
		setzeVeranstaltung("v0")

	Else
		VERANSTALTUNG_ID = AppGlobalFunktionen.DBGet("VeranstaltungID","v0")
		If VERANSTALTUNG_ID <> "v0" Then
			lstViewVeranstaltung_markiereZeile(VERANSTALTUNG_ID)
		Else
			Dim idx As String = "v" & (freieid -1)
			VERANSTALTUNG_ID = idx
			lstViewVeranstaltung_markiereZeile(idx)
		End If

	End If

	UpdateLayout

End Sub

Private Sub CreateVeranstaltungRow(Datum As String, Name As String) As B4XView
	'Erzeugt eine Zeile für die Veranstaltungsliste.
	Log("Settings-CreateVeranstaltungRow")

	Dim panel As B4XView = xui.CreatePanel("")
	panel.SetLayoutAnimated(0, 0, 0, lstVeranstaltungen.AsView.Width, 26dip)
	panel.LoadLayout("rowVeranstaltung")

	Dim row As Panel = panel.GetView(0)

	panel.SetLayoutAnimated(0, 0, 0, lstVeranstaltungen.AsView.Width, row.Height)

	Dim lblDatum As Label = row.GetView(0)
	lblDatum.Typeface = Typeface.DEFAULT
	lblDatum.TextColor = AppGlobalFunktionen.COLORBLACK
	lblDatum.Padding = Array As Int(5dip, 5dip, 5dip, 5dip)

	Dim lblVeranstaltung As Label = row.GetView(1)

	lblDatum.Text = Datum
	lblVeranstaltung.Text = Name

	lblVeranstaltung.Gravity = Gravity.LEFT + Gravity.CENTER_VERTICAL
	lblVeranstaltung.Typeface = Typeface.DEFAULT
	lblVeranstaltung.TextColor = AppGlobalFunktionen.COLORBLACK
	lblVeranstaltung.Padding = Array As Int(5dip, 5dip, 5dip, 5dip)

	Return panel

End Sub

Private Sub pruefeDBVerein
	'Prüft, ob die zuletzt gespeicherte Veranstaltung
	'im Vereinsbestand vorhanden ist.
	Log("Settings-pruefeDBVerein")

	Dim veranstaltunghandenvorhanden As Boolean = False
	Dim gespeicherteid As String = AppGlobalFunktionen.DBGet("VeranstaltungID", "v0")

	If VERANSTALTUNGEN.IsInitialized And VERANSTALTUNGEN.Size > 0 Then
		For Each key As String In VERANSTALTUNGEN.Keys
			VERANSTALTUNG_ID = key
			If key = gespeicherteid Then
				veranstaltunghandenvorhanden = True
				Exit
			End If
		Next
	End If

	If Not(veranstaltunghandenvorhanden) Then
		lblVeranstaltung.Text = "- noch nicht ausgewählt -"
		lblDatum.Text = "- bitte auswählen -"

		VERANSTALTUNG_ID = "v0"
		VERANSTALTUNG_NEU_ID = "v1"

		AppGlobalFunktionen.DBPut("VeranstaltungID", "v0")
	End If

End Sub

Private Sub setzeVeranstaltung(vid As String)
	'Übernimmt die Daten der ausgewählten Veranstaltung
	'in die Eingabefelder der Seite.
	Log($"Settings-setzeVeranstaltung (${vid})"$)
		
	disableVSTNG

	Dim datum As String = AppGlobalFunktionen.DateUtils_FormatCustom(DateTime.Now, "dd.MM.yyyy")
	dprDatum.Text = datum
	dprDatum.Enabled = True
	dprDatum.TextColor = AppGlobalFunktionen.COLORGREEN

	AppGlobalFunktionen.EditTextSetValue(tbxVeranstaltung, "")
	AppGlobalFunktionen.EditTextSetValue(tbxAnzahl, "")

	btnAuswahl.Enabled = False
	btnVerstgDelete.Enabled = False
	btnVerstgSpeichern.Enabled = False
	
	lblClosed.Visible = False

	btnAuswahl.TextColor = AppGlobalFunktionen.COLORGrey
	btnVerstgDelete.TextColor = AppGlobalFunktionen.COLORGrey
	btnVerstgSpeichern.TextColor = AppGlobalFunktionen.COLORGrey

	If vid = "v0" Then Return
	
	Dim veranstaltung As Map
	If VERANSTALTUNGEN.IsInitialized And VERANSTALTUNGEN.ContainsKey(vid) Then
		veranstaltung = VERANSTALTUNGEN.Get(vid)
	Else
		veranstaltung.Initialize
	End If

	Dim datum As String = veranstaltung.GetDefault("Datum", AppGlobalFunktionen.DateUtils_FormatCustom(DateTime.Now, "dd.MM.yyyy"))
	dprDatum.Text = datum

	Dim datumspl() As String = Regex.Split("\.", datum)
	If datumspl.Length >= 3 Then
		DPRYEAR = datumspl(2)
		DPRMONTH = datumspl(1)
		DPRDAY = datumspl(0)
	End If
	
	AppGlobalFunktionen.EditTextSetValue(tbxVeranstaltung, veranstaltung.GetDefault("Name", "unbenannt"))
	AppGlobalFunktionen.EditTextSetValue(tbxAnzahl, veranstaltung.GetDefault("Teilnehmerzahl", AppGlobalFunktionen.DBGet("Teilnehmerzahl", "1")))

	If veranstaltung.GetDefault("Status", "offen") = "offen" Then
		dprDatum.Enabled = True
		dprDatum.TextColor = AppGlobalFunktionen.COLORGREEN

		AppGlobalFunktionen.EditTextEnabled(tbxVeranstaltung, True)
		AppGlobalFunktionen.EditTextEnabled(tbxAnzahl, True)

	Else
		dprDatum.Enabled = False
		dprDatum.TextColor = AppGlobalFunktionen.COLORGrey

		lblClosed.Visible = True

	End If
		
	btnAuswahl.Enabled = True
	btnAuswahl.TextColor = AppGlobalFunktionen.COLORBLUE
	btnVerstgDelete.Enabled = True
	btnVerstgDelete.TextColor = AppGlobalFunktionen.COLORGREEN
	
End Sub

Private Sub saveVSTNG
	'Speichert die aktuell bearbeitete Veranstaltung
	'in der Firebase-Datenbank.
	Log("Settings-saveVSTNG")

	disableVSTNG

	Dim dbkey As String = VERANSTALTUNG_ID

	If dbkey = "v0" Then
		dbkey = VERANSTALTUNG_NEU_ID
		VERANSTALTUNG_ID = VERANSTALTUNG_NEU_ID
	End If

	Dim daten As Map = CreateMap("Datum": dprDatum.Text, "Name": AppGlobalFunktionen.EditTextGetValue(tbxVeranstaltung), "Teilnehmerzahl": AppGlobalFunktionen.EditTextGetValue(tbxAnzahl), "Status": "offen")
	Log("datel: " & daten)

	AKTUELLEWEBURL = AppGlobalFunktionen.URLVERANSTALTUNGEN & "/" & dbkey & ".json?auth=" & AppGlobalFunktionen.GetIdToken

	DBDATENTYP = "addVSTNG"

	Dim jg As JSONGenerator
	jg.Initialize(daten)

	ExecuteHttp("PUT", AKTUELLEWEBURL, jg.ToString)

	Dim aktivevid As String = AppGlobalFunktionen.DBGet("VeranstaltungID", "v0")
	If VERANSTALTUNG_ID = aktivevid Then
		saveDBvstng
	End If

	enableVSTNG

End Sub

Private Sub saveDBvstng
	'Speichert die aktuell ausgewählte Veranstaltung
	'im lokalen Datenbestand.
	Log("Settings-saveDBvstng")

	lblVeranstaltung.Text = AppGlobalFunktionen.EditTextGetValue(tbxVeranstaltung)
	lblDatum.Text = dprDatum.Text
	
	lblVeranstaltung.Text = "- xxx -"
	lblDatum.Text = "- xxx -"

	AppGlobalFunktionen.DBPut("VeranstaltungID", VERANSTALTUNG_ID)
	AppGlobalFunktionen.DBPut("VeranstaltungName", AppGlobalFunktionen.EditTextGetValue(tbxVeranstaltung))
	AppGlobalFunktionen.DBPut("VeranstaltungDatum", dprDatum.Text)
	AppGlobalFunktionen.DBPut("VeranstaltungAnzahl", AppGlobalFunktionen.EditTextGetValue(tbxAnzahl))
	
	Log("DB-VeranstaltungID:     " & AppGlobalFunktionen.DBGet("VeranstaltungID","-.-"))
	Log("   VeranstaltungID:     " & VERANSTALTUNG_ID)
	Log("DB-VeranstaltungName:   " & AppGlobalFunktionen.DBGet("VeranstaltungName","-.-"))
	Log("   VeranstaltungName:   " & AppGlobalFunktionen.EditTextGetValue(tbxVeranstaltung))
	Log("DB-VeranstaltungDatum:  " & AppGlobalFunktionen.DBGet("VeranstaltungDatum","0"))
	Log("   VeranstaltungDatum:  " & dprDatum.Text)
	Log("DB-VeranstaltungAnzahl: " & AppGlobalFunktionen.DBPut("VeranstaltungAnzahl","0"))
	Log("   VeranstaltungAnzahl: " & AppGlobalFunktionen.EditTextGetValue(tbxAnzahl))
	

End Sub

Private Sub delWertungsliste(vid As String)
	'Löscht die Ergebnisdaten einer Veranstaltung.
	Log("Settings-delWertungsliste")

	disableVSTNG

	If VERANSTALTUNGEN.IsInitialized And VERANSTALTUNGEN.ContainsKey(vid) Then
		Dim veranstaltung As Map = VERANSTALTUNGEN.Get(vid)
		Dim datumstr As String = veranstaltung.GetDefault("Datum", "00.00.0000")
		Dim datumspl() As String = Regex.Split("\.", datumstr)

		If datumspl.Length >= 3 Then
			DBDATENTYP = "delErgebnis"
			AKTUELLEWEBURL = AppGlobalFunktionen.URLERGEBNISSE & "/e" & datumspl(2) & datumspl(1) & datumspl(0) & ".json?auth=" & AppGlobalFunktionen.GetIdToken
			ExecuteHttp("DELETE", AKTUELLEWEBURL, "")
		End If
	End If

End Sub

Private Sub delVeranstaltung(vid As String)
	'Löscht eine Veranstaltung aus der Datenbank.
	Log("Settings-delVeranstaltung")

	disableVSTNG

	If VERANSTALTUNGEN.IsInitialized And VERANSTALTUNGEN.ContainsKey(vid) Then
		Dim veranstaltung As Map = VERANSTALTUNGEN.Get(vid)
		Dim veranstaltungsname As String = veranstaltung.GetDefault("Name", "unbenannt")
		Dim veranstaltungsdatum As String = veranstaltung.GetDefault("Datum", AppGlobalFunktionen.DateUtils_FormatCustom(DateTime.Now, "dd.MM.yyyy"))

		ToastMessageShow( _
            "Die Veranstaltung " & _
            veranstaltungsname & _
            " vom " & _
            veranstaltungsdatum & _
            " wird gelöscht!", _
            False)

		If VERANSTALTUNG_ID = vid Then
			VERANSTALTUNG_ID = "v0"
			AppGlobalFunktionen.DBPut("VeranstaltungID", "v0")
		End If
		
		DBDATENTYP = "delVeranstaltung"
		AKTUELLEWEBURL = AppGlobalFunktionen.URLVERANSTALTUNGEN & "/" & vid & ".json?auth=" & AppGlobalFunktionen.GetIdToken
		ExecuteHttp("DELETE", AKTUELLEWEBURL, "")
	End If

	enableVSTNG

End Sub

Private Sub pruefeInhalt
	'Prüft die Eingaben einer Veranstaltung und aktiviert
	'gegebenenfalls die Speichern-Funktion.
	Log("Settings-pruefeInhalt")

	btnVerstgSpeichern.Enabled = False
	btnVerstgSpeichern.TextColor = AppGlobalFunktionen.COLORGREY

	btnAuswahl.Enabled = False
	btnAuswahl.TextColor = AppGlobalFunktionen.COLORGREY

	If AppGlobalFunktionen.EditTextGetValue(tbxVeranstaltung).Trim <> "" Then
		If IsNumber(AppGlobalFunktionen.EditTextGetValue(tbxAnzahl)) Then
			Dim anzahlplaetze As Int = AppGlobalFunktionen.EditTextGetValue(tbxAnzahl)
			If anzahlplaetze > 0 Then
				btnVerstgSpeichern.Enabled = True
				btnVerstgSpeichern.TextColor = AppGlobalFunktionen.COLORGREEN
			End If
		End If
	End If

End Sub

Private Sub lstViewVeranstaltung_markiereZeile(VstngID As String)
	'Markiert eine Zeile in der Veranstaltungsliste.
	Log("Settings-lstViewVeranstaltung_markiereZeile")
	Log($"VstngID: ${VstngID}, VERANSTALTUNG_LST_ID: ${VERANSTALTUNG_LST_ID}"$)
	
	If VstngID = "v0" Then Return
	
	' alte Markierung entfernen
	If VERANSTALTUNG_LST_ID <> "" Then
		Dim alterindex As Int = VERANSTALTUNGSINDEX.Get(VERANSTALTUNG_LST_ID)
		If alterindex >= 0 And alterindex < lstVeranstaltungen.Size Then
			Dim panelzeile As B4XView = lstVeranstaltungen.GetPanel(alterindex)
			Dim basispanel As B4XView = panelzeile.GetView(0)
			
			Dim lblDatum As Label = basispanel.GetView(0)
			lblDatum.Color = Colors.Transparent

			Dim lblVeranstaltung As Label = basispanel.GetView(1)
			lblVeranstaltung.Color = Colors.Transparent
		End If
	End If

	' neue Markierung setzen
	Dim index As Int = VERANSTALTUNGSINDEX.Get(VstngID)
	If index < 0 Or index >= lstVeranstaltungen.Size Then Return

	Dim panelzeile As B4XView = lstVeranstaltungen.GetPanel(index)
	Dim basispanel As B4XView = panelzeile.GetView(0)

	Dim lblDatum As Label =  basispanel.GetView(0)
	lblDatum.Color = AppGlobalFunktionen.COLORORANGE

	Dim lblVeranstaltung As Label = basispanel.GetView(1)
	lblVeranstaltung.Color = AppGlobalFunktionen.COLORORANGE
	
	VERANSTALTUNG_LST_ID = VstngID
	setzeVeranstaltung(VstngID)

End Sub

'---------------------------------------------------------------------------------------------------------------------------------------------------------
' Teilnehmerbereich
'---------------------------------------------------------------------------------------------------------------------------------------------------------
Private Sub disableTLN
	'Sperrt die Bearbeitung eines Teilnehmers.
	Log("Settings-disableTLN")

	btnTLNDelete.Enabled = False
	btnTLNSpeichern.Enabled = False
	'tbxTeilnehmer.Enabled = False
	AppGlobalFunktionen.EditTextEnabled(tbxTeilnehmer, False)

	btnTLNDelete.TextColor = AppGlobalFunktionen.COLORGREY
	btnTLNSpeichern.TextColor = AppGlobalFunktionen.COLORGREY

End Sub

Private Sub enableTLN
	'Aktiviert die Bearbeitung eines Teilnehmers.
	Log("Settings-enableTLN")

	btnTLNDelete.Enabled = True
	btnTLNSpeichern.Enabled = False
	AppGlobalFunktionen.EditTextEnabled(tbxTeilnehmer, True)

	btnTLNDelete.TextColor = AppGlobalFunktionen.COLORGREEN
	btnTLNSpeichern.TextColor = AppGlobalFunktionen.COLORGREY

End Sub

Private Sub holeTLN
	'Lädt die Teilnehmerliste des aktuell ausgewählten Vereins.
	Log("Settings-holeTLN")

	DBDATENTYP = "Teilnehmer"
	AKTUELLEWEBURL = AppGlobalFunktionen.URLTEILNEHMER & ".json?auth=" & AppGlobalFunktionen.GetIdToken
	ExecuteHttp("GET", AKTUELLEWEBURL, "")

End Sub

Private Sub ErzeugeTeilnehmerliste(response As String)
	'Lädt die Teilnehmerdaten aus der Datenbank,
	'sortiert die Anzeige alphabetisch und ermittelt
	'die nächste freie Teilnehmer-ID.

	Log("Settings-ErzeugeTeilnehmerliste")
	Log("response: " & response)

	'--------------------------------------------------
	' Teilnehmerliste vorbereiten
	'--------------------------------------------------
	lstTeilnehmer.Clear
	TEILNEHMERINDEX.Clear
	TEILNEHMER.Initialize

	Dim bs As JavaObject
	bs.InitializeNewInstance("java.util.BitSet", Array(1))

	'--------------------------------------------------
	' Kopfzeile Teilnehmerliste
	'--------------------------------------------------
	Dim panel As B4XView

	panel = CreateTeilnehmerRow("Teilnehmer", False)
	lstTeilnehmer.Add(panel, 0)

	Dim pnlrow As Panel = panel.GetView(0)

	Dim lblName As Label = pnlrow.GetView(0)
	lblName.Color = AppGlobalFunktionen.COLORGREEN
	lblName.TextColor = AppGlobalFunktionen.COLORWhite
	lblName.Typeface = Typeface.DEFAULT_BOLD
	lblName.Gravity = Gravity.CENTER_HORIZONTAL + Gravity.CENTER_VERTICAL

	'--------------------------------------------------
	' Virtuellen Teilnehmer immer anlegen
	'--------------------------------------------------
	panel = CreateTeilnehmerRow("< neuer Teilnehmer >", False)
	lstTeilnehmer.Add(panel, "t0")
	TEILNEHMERINDEX.Put("t0", lstTeilnehmer.Size - 1)

	Dim row As Panel = panel.GetView(0)

	Dim lblteilnehmer As Label = row.GetView(0)
	lblteilnehmer.TextColor = AppGlobalFunktionen.COLORBLUE
	lblteilnehmer.Typeface = Typeface.CreateNew(Typeface.DEFAULT, Typeface.STYLE_BOLD_ITALIC)

	'--------------------------------------------------
	' Teilnehmerdaten aus JSON einlesen
	'--------------------------------------------------
	If response <> "" And response <> "null" Then

		Dim jp As JSONParser
		jp.Initialize(response)

		Dim rootMap As Map = jp.NextObject

		Dim teilnehmerliste As List
		teilnehmerliste.Initialize

		For Each key As String In rootMap.Keys

			Dim innerMap As Map = rootMap.Get(key)

			Dim item As PersonItem
			item.Initialize
			item.ID = key
			item.Name = innerMap.Get("Name")

			teilnehmerliste.Add(item)

		Next

		'--------------------------------------------------
		' Teilnehmer alphabetisch sortieren
		'--------------------------------------------------
		teilnehmerliste.SortTypeCaseInsensitive("Name", True)

		'--------------------------------------------------
		' Kopfzeile aktualisieren
		'--------------------------------------------------
		lblName.Text = "Teilnehmer (" & teilnehmerliste.Size & ")"

		'--------------------------------------------------
		' Teilnehmer übernehmen
		'--------------------------------------------------
		bs.InitializeNewInstance("java.util.BitSet", Array(teilnehmerliste.Size + 1))

		For Each item As PersonItem In teilnehmerliste

			Dim id As Int = item.ID.Replace("t", "")

			bs.RunMethod("set", Array(id))

			TEILNEHMER.Put(item.ID, item.Name)

			lstTeilnehmer.Add( _
				CreateTeilnehmerRow( _
					item.Name, _
					lstTeilnehmer.Size Mod 2 <> 0), _
				item.ID)

			TEILNEHMERINDEX.Put( _
				item.ID, _
				lstTeilnehmer.Size - 1)

		Next

	End If

	'--------------------------------------------------
	' Nächste freie Teilnehmer-ID ermitteln
	'--------------------------------------------------
	Dim freieid As Int = bs.RunMethod("nextClearBit", Array(1))
	TEILNEHMER_NEU_ID = "t" & freieid

	Log("TEILNEHMER_NEU_ID: " & TEILNEHMER_NEU_ID)

	'--------------------------------------------------
	' Aktuelle Auswahl markieren
	'--------------------------------------------------
	lstViewTeilnehmer_markiereZeile(TEILNEHMER_ID)

	UpdateLayout

End Sub

Private Sub CreateTeilnehmerRow(Name As String, grey As Boolean) As B4XView

	'Erzeugt eine Zeile für die Teilnehmerliste.
	Log("Settings-CreateTeilnehmerRow")

	Dim panel As B4XView = xui.CreatePanel("")
	panel.SetLayoutAnimated(0, 0, 0, lstTeilnehmer.AsView.Width, 26dip)
	panel.LoadLayout("rowTeilnehmer")

	Dim row As Panel = panel.GetView(0)

	panel.SetLayoutAnimated(0, 0, 0, lstTeilnehmer.AsView.Width, row.Height)

	Dim lblteilnehmer As Label = row.GetView(0)
	lblteilnehmer.Typeface = Typeface.DEFAULT
	lblteilnehmer.TextColor = AppGlobalFunktionen.COLORBLACK
	lblteilnehmer.Padding = Array As Int(5dip, 5dip, 5dip, 5dip)
	lblteilnehmer.Text = Name
	
	If grey Then lblteilnehmer.Color = AppGlobalFunktionen.COLORlightGREY

	Return panel

End Sub

Private Sub setzeTeilnehmer(tid As String)
	'Übernimmt die Daten des ausgewählten Teilnehmers
	'in die Eingabefelder.
	Log("Settings-setzeTeilnehmer")

	disableTLN

	AppGlobalFunktionen.EditTextSetValue(tbxTeilnehmer, "")

	If tid = "t0" Then 
		AppGlobalFunktionen.EditTextSetValue(tbxTeilnehmer, "")
		AppGlobalFunktionen.EditTextEnabled(tbxTeilnehmer, True)
	Else
		AppGlobalFunktionen.EditTextSetValue(tbxTeilnehmer, TEILNEHMER.Get(tid))
		enableTLN
	End If
	
	tbxTeilnehmer.RequestFocus

End Sub

Private Sub saveTLN
	'Speichert einen Teilnehmer in der Datenbank.
	Log("Settings-saveTLN")

	disableTLN

	Dim dbkey As String = TEILNEHMER_ID

	If TEILNEHMER_ID = "t0" Then
		dbkey = TEILNEHMER_NEU_ID
	End If

	Dim teilnehmername As String = tbxTeilnehmer.Text.Trim

	Dim vorhanden As Boolean = False
	For Each key As String In TEILNEHMER.Keys
		If TEILNEHMER.Get(key) = teilnehmername Then
			vorhanden = True
			Exit
		End If
	Next
	
	If vorhanden  Then
		MsgboxAsync( _
            "Der Teilnehmer " & _
            teilnehmername & _
            " ist bereits in der Teilnehmerliste vorhanden und kann nicht erneut angelegt werden. Zum Ändern bitte Teilnehmer auswählen und die Änderung speichern.", _
            "Speichern nicht möglich!")

	Else

		Dim teilnehmerdaten As Map = CreateMap("Name": teilnehmername)

		AKTUELLEWEBURL = AppGlobalFunktionen.URLTEILNEHMER & "/" & dbkey & ".json?auth=" & AppGlobalFunktionen.GetIdToken
		DBDATENTYP = "addTLN"

		Dim jg As JSONGenerator
		jg.Initialize(teilnehmerdaten)

		ExecuteHttp("PUT", AKTUELLEWEBURL, jg.ToString)

	End If

	enableTLN

End Sub

Private Sub delTLN(tid As String)
	'Löscht einen Teilnehmer aus der Datenbank.
	Log("Settings-delTLN")

	disableTLN

	ToastMessageShow("Der Teilnehmer wird gelöscht!", False)
	DBDATENTYP = "delTeilnehmer"
	AKTUELLEWEBURL = AppGlobalFunktionen.URLTEILNEHMER & "/" & tid & ".json?auth=" & AppGlobalFunktionen.GetIdToken
	ExecuteHttp("DELETE", AKTUELLEWEBURL, "")

	enableTLN

End Sub

Private Sub lstViewTeilnehmer_markiereZeile(TeilnehmerID As String)
	'Markiert eine Zeile in der Teilnehmerliste.
	Log("Settings-lstViewTeilnehmer_markiereZeile")
	Log($"TeilnehmerID: ${TeilnehmerID}, TEILNEHMER_LST_ID: ${TEILNEHMER_LST_ID}"$)

	' alte Markierung entfernen
	If TEILNEHMER_LST_ID <> "" Then
		Dim alterindex As Int = TEILNEHMERINDEX.Get(TEILNEHMER_LST_ID)
		If alterindex >= 0 And alterindex < lstTeilnehmer.Size Then
			Dim panelzeile As B4XView = lstTeilnehmer.GetPanel(alterindex)
			Dim basispanel As B4XView = panelzeile.GetView(0)
			Dim lblteilnehmer As Label = basispanel.GetView(0)
			lblteilnehmer.Color = Colors.Transparent
			If alterindex Mod 2 <> 0 Then lblteilnehmer.Color = AppGlobalFunktionen.COLORlightGREY
		End If
	End If

	' neue Markierung setzen
	Dim index As Int = TEILNEHMERINDEX.Get(TeilnehmerID)
	If index < 0 Or index >= lstTeilnehmer.Size Then Return

	Dim panelzeile As B4XView = lstTeilnehmer.GetPanel(index)
	Dim basispanel As B4XView = panelzeile.GetView(0)

	Dim lblteilnehmer As Label = basispanel.GetView(0)
	lblteilnehmer.Color = AppGlobalFunktionen.COLORORANGE
	
	TEILNEHMER_LST_ID = TeilnehmerID
	setzeTeilnehmer(TeilnehmerID)

End Sub

'---------------------------------------------------------------------------------------------------------------------------------------------------------
' Firebase / Kommunikation
'---------------------------------------------------------------------------------------------------------------------------------------------------------
Private Sub ExecuteHttp(method As String, url As String, payload As String)
	'Führt eine HTTP-Anfrage aus und verarbeitet das Ergebnis.
	Log("Settings-ExecuteHttp")

	Dim datentyp As String = DBDATENTYP

	Dim jobhttp As HttpJob
	jobhttp.Initialize(datentyp, Me)

	Select method
		Case "GET"
			jobhttp.Download(url)

		Case "PUT"
			jobhttp.PutString(url, payload)
			jobhttp.GetRequest.SetContentType("application/json")

		Case "DELETE"
			jobhttp.Delete(url)
	End Select

	Wait For (jobhttp) JobDone(jobhttp As HttpJob)

	If jobhttp.Success Then
		GotHttp(datentyp, url, jobhttp.GetString)

	Else
		If jobhttp.ErrorMessage.ToLowerCase.Contains("unable to resolve") _
            Or jobhttp.ErrorMessage.ToLowerCase.Contains("connect") _
            Or jobhttp.ErrorMessage.ToLowerCase.Contains("timeout") Then

			setzeOffline

		Else
			ToastMessageShow("Fehler: " & jobhttp.ErrorMessage, True)

		End If

	End If

	jobhttp.Release

	startTimer

End Sub

Private Sub GotHttp(datentyp As String, requrl As String, responsecontent As String)

	'Verarbeitet die Antworten der Datenbankabfragen.
	Log("Settings-GotHttp")
	Log($"datentyp: ${datentyp}, responsecontent: ${responsecontent}"$)


	Select datentyp
		Case "Teilnehmer"
            Log("Teilnehmer")
			DBDATENTYP = ""
			
			ErzeugeTeilnehmerliste(responsecontent)

		Case "Veranstaltungen"
			Log("Veranstaltungen")
			DBDATENTYP = ""
			
			pruefeDBVerein
			ErzeugeVeranstaltungsliste(responsecontent)

			holeTLN

		Case "addVSTNG"
			Log("addVSTNG")
			DBDATENTYP = ""
			holeVeranstaltungen

		Case "addTLN"
			Log("addTLN")
			DBDATENTYP = ""
			holeTLN

		Case "delTeilnehmer"
			Log("delTeilnehmer")
			DBDATENTYP = ""
			TEILNEHMER_ID = "t0"
			TEILNEHMER_LST_ID = ""
			holeTLN

		Case "delVeranstaltung"
			Log("delVeranstaltung")
			DBDATENTYP = ""

			If VERANSTALTUNG_ID = AppGlobalFunktionen.DBGet("VeranstaltungID", "v0") Then
				VERANSTALTUNG_ID = "v0"
				VERANSTALTUNG_LST_ID = ""
				AppGlobalFunktionen.DBPut("VeranstaltungID", "v0")
			End If

			holeVeranstaltungen

		Case "delErgebnis"
			Log("delErgebnis")
			DBDATENTYP = ""
			delVeranstaltung(VERANSTALTUNG_ID)

		Case Else
			MsgboxAsync("(" & DBDATENTYP & ")" & requrl, "Da stimmt etwas nicht!")

	End Select

End Sub

'---------------------------------------------------------------------------------------------------------------------------------------------------------
' Veranstaltungs-Events
'---------------------------------------------------------------------------------------------------------------------------------------------------------
Private Sub lstVeranstaltungen_ItemClick(Position As Int, Value As Object)
	'Übernimmt die ausgewählte Veranstaltung.
	Log("Settings-lstVeranstaltungen_ItemClick")
	Log($"Position: ${Position}, Value: ${Value}"$)
	
	VERANSTALTUNG_ID = Value
	lstViewVeranstaltung_markiereZeile(VERANSTALTUNG_ID)

End Sub

Private Sub dprDatum_Click
	'Öffnet den DatePicker und übernimmt das ausgewählte Datum.
	Log("Settings-dprDatum_Click")

	Dim ctxt As JavaObject
	ctxt.InitializeContext

	Dim listener As Object = ctxt.CreateEventFromUI("android.app.DatePickerDialog$OnDateSetListener", "DateSet", Null)

	Dim dlg As JavaObject
	dlg.InitializeNewInstance("android.app.DatePickerDialog", Array(ctxt, listener, DPRYEAR, DPRMONTH - 1, DPRDAY))
	dlg.RunMethod("show", Null)

	Wait For DateSet_Event(MethodName As String, Args() As Object)

	If Args.Length >= 4 Then
		DPRYEAR = Args(1)

		Dim mzerobased As Int = Args(2)
		DPRMONTH = mzerobased + 1
		
		DPRDAY = Args(3)

		Dim ticks As Long = AppGlobalFunktionen.DateUtils_SetDate(DPRYEAR, DPRMONTH, DPRDAY)
		dprDatum.Text = AppGlobalFunktionen.DateUtils_FormatCustom(ticks, "dd.MM.yyyy")

		btnAuswahl.TextColor = 0xFF888888

		If dprDatum.Text <> AppGlobalFunktionen.DBGet("VeranstaltungDatum", "") Then
			Dim neu As Boolean = True

			If VERANSTALTUNGEN.IsInitialized Then
				For Each key As String In VERANSTALTUNGEN.Keys
					Dim veranstaltung As Map = VERANSTALTUNGEN.Get(key)
					Dim datum As String = veranstaltung.GetDefault("Datum", "-")

					If dprDatum.Text = datum Then
						neu = False
						disableVSTNG
						VERANSTALTUNG_ID = key
						enableVSTNG
						Exit
					End If
				Next
			End If

			If neu Then
				VERANSTALTUNG_ID = VERANSTALTUNG_NEU_ID
				disableVSTNG
				
				''Neue Standardwerte im Tag hinterlegen, da deaktivierte EditText-Felder ihren Inhalt im Tag speichern.
				'tbxVeranstaltung.Tag = "unbenannt"
				'tbxAnzahl.Tag = AppGlobalFunktionen.DBGet("Teilnehmerzahl", "1")
				
				AppGlobalFunktionen.EditTextSetValue(tbxVeranstaltung, "unbenannt")
				AppGlobalFunktionen.EditTextSetValue(tbxAnzahl, "1")
				
				enableVSTNG

				Dim anzahlplaetze As Int = 0
				If IsNumber(AppGlobalFunktionen.EditTextGetValue(tbxAnzahl)) Then anzahlplaetze = AppGlobalFunktionen.EditTextGetValue(tbxAnzahl)
				If anzahlplaetze > 0 Then
					btnVerstgSpeichern.Enabled = True
					btnVerstgSpeichern.TextColor = AppGlobalFunktionen.COLORGREEN
				End If

				btnVerstgDelete.Enabled = False
				btnVerstgDelete.TextColor = AppGlobalFunktionen.COLORGREY
				btnAuswahl.TextColor = AppGlobalFunktionen.COLORGREY
			End If
		End If
	End If

	startTimer

End Sub

Private Sub btnAuswahl_Click
    'Öffnet die Auswahl der Veranstaltungen.
	Log("Settings-btnAuswahl_Click")

	SCREENOFF.Enabled = False
	''VERANSTALTUNG_ID = WEBVIEWVERANSTALTUNG_ID
	saveDBvstng
	CloseSettings

End Sub

Private Sub btnVerstgDelete_Click

	'Löscht die aktuell ausgewählte Veranstaltung
	'nach Bestätigung durch den Benutzer.
	Log("Settings-btnVerstgDelete_Click")

	startTimer

	Msgbox2Async( _
        "Die Veranstaltung und deren Wertungsliste werden unwiederbringlich gelöscht! Wirklich löschen?", _
        "Veranstaltung wirklich löschen?", _
        "Löschen", _
        "", _
        "Abbrechen", _
        Null, _
        True)

	Wait For Msgbox_Result(res As Int)
	Log("DialogResponse = " & res)

	If res = DialogResponse.POSITIVE Then
		Log("DialogResponse.POSITIVE")
		delWertungsliste(VERANSTALTUNG_ID)
		startTimer
	End If

End Sub

Private Sub btnVerstgSpeichern_Click
	'Speichert die aktuelle Veranstaltung und prüft
	'vorher eine mögliche Reduzierung der Platzanzahl.
	Log("Settings-btnVerstgSpeichern_Click")

	startTimer

	Dim neueplatzanzahl As Int = 0
	If IsNumber(AppGlobalFunktionen.EditTextGetValue(tbxAnzahl)) Then
		neueplatzanzahl = AppGlobalFunktionen.EditTextGetValue(tbxAnzahl)
	End If

	Dim bisherigeplatzanzahl As Int = 0
	
	If VERANSTALTUNGEN.IsInitialized And VERANSTALTUNGEN.ContainsKey(VERANSTALTUNG_ID) Then
		Dim veranstaltung As Map = VERANSTALTUNGEN.Get(VERANSTALTUNG_ID)
		bisherigeplatzanzahl = veranstaltung.GetDefault("Teilnehmerzahl", AppGlobalFunktionen.DBGet("Teilnehmerzahl", "1"))
	End If

	If neueplatzanzahl < bisherigeplatzanzahl Then

		Msgbox2Async( _
            "Die Anzahl der Plätze wurde reduziert. Werden die geänderten Daten der Veranstaltung gespeichert, gehen ggf. Informationen in der Wertungsliste der Veranstaltung unwiederbringlich verloren.", _
            "Veranstaltung - Plätze", _
            "Trotzdem speichern.", _
            "", _
            "Abbrechen", _
            Null, _
            True)

		Wait For Msgbox_Result(res As Int)

		If res = DialogResponse.POSITIVE Then
			saveVSTNG
			startTimer
		End If

	Else

		saveVSTNG

	End If

End Sub

Private Sub tbxVeranstaltung_FocusChanged(HasFocus As Boolean)
	'Positioniert den Cursor am Eingabeende.
	Log("Settings-tbxVeranstaltung_FocusChanged")

	If HasFocus Then
		tbxVeranstaltung.SelectionStart = AppGlobalFunktionen.EditTextGetValue(tbxVeranstaltung).Length
	End If

End Sub

Private Sub tbxVeranstaltung_TextChanged(Old As String, New As String)
	'Prüft Änderungen an der Veranstaltungsbezeichnung.
	Log("Settings-tbxVeranstaltung_TextChanged")

	If DOCHANGE = False Then Return

	DOCHANGE = False

	If tbxVeranstaltung.Enabled Then
		pruefeInhalt
	End If

	DOCHANGE = True

	startTimer

End Sub

Private Sub tbxAnzahl_FocusChanged(HasFocus As Boolean)
	'Positioniert den Cursor am Eingabeende
	'oder blendet die Tastatur aus.
	Log("Settings-tbxAnzahl_FocusChanged")

	If HasFocus Then
		tbxAnzahl.SelectionStart = AppGlobalFunktionen.EditTextGetValue(tbxAnzahl).Length
	End If

End Sub

Private Sub tbxAnzahl_TextChanged(Old As String, New As String)
	'Prüft die Eingabe der Platzanzahl und
	'aktualisiert den Speichern-Status.
	Log("Settings-tbxAnzahl_TextChanged")

	If DOCHANGE = False Then Return

	DOCHANGE = False

	If tbxAnzahl.Enabled Then
		If IsNumber(AppGlobalFunktionen.EditTextGetValue(tbxAnzahl)) Then
			Dim wert As Int = Abs(AppGlobalFunktionen.EditTextGetValue(tbxAnzahl))
			AppGlobalFunktionen.EditTextSetValue(tbxAnzahl, wert) 
		End If

		pruefeInhalt

		tbxAnzahl.SelectionStart = AppGlobalFunktionen.EditTextGetValue(tbxAnzahl).Length

	End If

	DOCHANGE = True

	startTimer

End Sub

'---------------------------------------------------------------------------------------------------------------------------------------------------------
' Teilnehmer-Events
'---------------------------------------------------------------------------------------------------------------------------------------------------------
Private Sub lstTeilnehmer_ItemClick (Index As Int, Value As Object)
	'Übernimmt den ausgewählten Teilnehmer.
	Log("Settings-lstTeilnehmer_ItemClick")
	Log($"Index: ${Index}, Value: ${Value}"$)

	TEILNEHMER_ID = Value
	lstViewTeilnehmer_markiereZeile(TEILNEHMER_ID)

End Sub

Private Sub btnTLNDelete_Click
	'Löscht den aktuell ausgewählten Teilnehmer
	'nach Bestätigung durch den Benutzer.
	Log("Settings-btnTLNDelete_Click")

	startTimer

	Msgbox2Async( _
        tbxTeilnehmer.Text & _
        " aus der Liste der Teilnehmer löschen?", _
        "Teilnehmer wirklich löschen?", _
        "Löschen", _
        "", _
        "Abbrechen", _
        Null, _
        True)

	Wait For Msgbox_Result(res As Int)

	If res = DialogResponse.POSITIVE Then
		delTLN(TEILNEHMER_ID)
		startTimer
	End If

End Sub

Private Sub btnTLNSpeichern_Click
	'Speichert den aktuellen Teilnehmer.
	Log("Settings-btnTLNSpeichern_Click")

	saveTLN
	startTimer

End Sub

Private Sub tbxTeilnehmer_FocusChanged(HasFocus As Boolean)
	'Positioniert den Cursor am Eingabeende
	'oder blendet die Tastatur aus.
	Log("Settings-tbxTeilnehmer_FocusChanged")

	If HasFocus Then
		tbxTeilnehmer.SelectionStart = tbxTeilnehmer.Text.Length
	End If

End Sub

Private Sub tbxTeilnehmer_TextChanged(Old As String, New As String)
	'Bereinigt die Eingabe und steuert die
	'Freigabe der Teilnehmer-Speicherung.
	Log("Settings-tbxTeilnehmer_TextChanged")

	If DOCHANGE = False Then Return

	DOCHANGE = False

	Dim cleaned As String = _
        Regex.Replace( _
        "[^a-zA-Z0-9äöüÄÖÜßéèêëáàâçñ -]", _
        tbxTeilnehmer.Text, _
        "")

	Dim sb As StringBuilder
	sb.Initialize

	Dim doupper As Boolean = True

	For i = 0 To cleaned.Length - 1

		Dim letter As String = _
            cleaned.SubString2(i, i + 1)

		If letter = " " Or letter = "-" Then

			doupper = True
			sb.Append(letter)

		Else If letter = "," Then

			'Komma entfernen

		Else If doupper Then

			sb.Append(letter.ToUpperCase)
			doupper = False

		Else

			sb.Append(letter)

		End If

	Next

	tbxTeilnehmer.Text = sb.ToString

	btnTLNDelete.Enabled = False
	btnTLNDelete.TextColor = AppGlobalFunktionen.COLORGREY

	If tbxTeilnehmer.Text.Length >= 3 Then

		btnTLNSpeichern.Enabled = True
		btnTLNSpeichern.TextColor = AppGlobalFunktionen.COLORGREEN

	Else

		btnTLNSpeichern.Enabled = False
		btnTLNSpeichern.TextColor = AppGlobalFunktionen.COLORGREY

	End If

	DOCHANGE = True

	tbxTeilnehmer.SelectionStart = tbxTeilnehmer.Text.Length

	startTimer

End Sub
