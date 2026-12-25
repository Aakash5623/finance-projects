Attribute VB_Name = "EventStudyEngine"
'==============================================================================
' EVENT-STUDY ENGINE  (many events, each with its own estimation window)
' Project: Contagion or Correction? AI stocks around OpenAI's revenue miss and
'          Nvidia's governance crisis
'
' How it works:
'   * Every event has its own estimation window, read from the Events sheet
'     columns "Est start" and "Est end". If they are blank, the Settings
'     window is used (as in v1).
'   * Alpha, beta and sigma are estimated per event x firm.
'   * The Brown-Warner standard deviation is computed per event x group.
'   * The CAR sheet gets four extra columns for the regression:
'     Alpha, Beta, Est. days, Pre-event CAR(-10,-2).
'
' INPUT  (sheets written by 1_data.ipynb):
'   Returns  : Date | one column of daily simple returns per ticker (blank = no trade)
'   Sample   : Ticker | Name | Group | Region | Market index
'   Events   : Event | Day0 US | Day0 Asia | Type | ... | Est start | Est end
'   Settings : Setting | Value  ("Estimation start (US)", "Estimation end (US)",
'                                "Min estimation days")
'
' OUTPUT (cleared and rewritten on every run):
'   Params, AR, CAR, CAAR_path, Tests  (same layout as v1; Params has an Event column)
'
' Windows only (uses Scripting.Dictionary). Import with Alt+F11 -> File -> Import,
' run RunEventStudy (Alt+F8), save as .xlsm.
'==============================================================================
Option Explicit

Private Const TAU_MIN As Long = -10
Private Const TAU_MAX As Long = 10
Private Const N_WIN As Long = 3

Private Type FirmInfo
    Ticker As String
    FirmName As String
    Grp As String
    Region As String
    IndexTicker As String
    colR As Long
    colM As Long
    found As Boolean
End Type

Private Type FitInfo          ' one per event x firm
    ok As Boolean
    nEst As Long
    alpha As Double
    beta As Double
    sigma As Double
    r2 As Double
    meanM As Double
    sxx As Double
    note As String
End Type

'------------------------------------------------------------------------------
Public Sub RunEventStudy()
    Dim wb As Workbook: Set wb = ThisWorkbook
    Application.ScreenUpdating = False
    Application.Calculation = xlCalculationManual

    Dim winStart(1 To N_WIN) As Long, winEnd(1 To N_WIN) As Long, wName(1 To N_WIN) As String
    winStart(1) = 0:  winEnd(1) = 0: wName(1) = "(0,0)"
    winStart(2) = -1: winEnd(2) = 1: wName(2) = "(-1,+1)"
    winStart(3) = 0:  winEnd(3) = 5: wName(3) = "(0,+5)"

    '--- settings (fallback window)
    Dim defStart As Date, defEnd As Date, minN As Long
    defStart = CDate(ReadSetting(wb, "Estimation start (US)"))
    defEnd = CDate(ReadSetting(wb, "Estimation end (US)"))
    minN = CLng(ReadSetting(wb, "Min estimation days"))

    '--- returns
    Dim ret As Variant: ret = wb.Worksheets("Returns").UsedRange.Value
    Dim nR As Long, nC As Long: nR = UBound(ret, 1): nC = UBound(ret, 2)
    Dim colOf As Object: Set colOf = CreateObject("Scripting.Dictionary")
    Dim c As Long, r As Long
    For c = 2 To nC
        colOf(CStr(ret(1, c))) = c
    Next c
    Dim rowDate() As Date: ReDim rowDate(1 To nR)
    For r = 2 To nR
        rowDate(r) = CDate(ret(r, 1))
    Next r

    '--- sample
    Dim samp As Variant: samp = wb.Worksheets("Sample").UsedRange.Value
    Dim nF As Long, i As Long
    nF = 0
    For i = 2 To UBound(samp, 1)
        If Trim(CStr(samp(i, 1))) <> "" Then nF = nF + 1
    Next i
    Dim F() As FirmInfo: ReDim F(1 To nF)
    For i = 1 To nF
        F(i).Ticker = CStr(samp(i + 1, HeaderCol(samp, "Ticker")))
        F(i).FirmName = CStr(samp(i + 1, HeaderCol(samp, "Name")))
        F(i).Grp = CStr(samp(i + 1, HeaderCol(samp, "Group")))
        F(i).Region = CStr(samp(i + 1, HeaderCol(samp, "Region")))
        F(i).IndexTicker = CStr(samp(i + 1, HeaderCol(samp, "Market index")))
        F(i).found = colOf.Exists(F(i).Ticker) And colOf.Exists(F(i).IndexTicker)
        If F(i).found Then F(i).colR = colOf(F(i).Ticker): F(i).colM = colOf(F(i).IndexTicker)
    Next i

    '--- events (with optional per-event estimation window)
    Dim ev As Variant: ev = wb.Worksheets("Events").UsedRange.Value
    Dim nE As Long, j As Long
    nE = 0
    For j = 2 To UBound(ev, 1)
        If Trim(CStr(ev(j, 1))) <> "" Then nE = nE + 1
    Next j
    Dim eId() As String, eType() As String, d0US() As Date, d0Asia() As Date, eS() As Date, eE() As Date
    ReDim eId(1 To nE): ReDim eType(1 To nE): ReDim d0US(1 To nE): ReDim d0Asia(1 To nE)
    ReDim eS(1 To nE): ReDim eE(1 To nE)
    Dim cS As Long, cE As Long: cS = FindCol(ev, "Est start"): cE = FindCol(ev, "Est end")
    For j = 1 To nE
        eId(j) = CStr(ev(j + 1, HeaderCol(ev, "Event")))
        eType(j) = CStr(ev(j + 1, HeaderCol(ev, "Type")))
        d0US(j) = CDate(ev(j + 1, HeaderCol(ev, "Day0 US")))
        d0Asia(j) = CDate(ev(j + 1, HeaderCol(ev, "Day0 Asia")))
        eS(j) = defStart: eE(j) = defEnd
        If cS > 0 Then
            If IsDate(ev(j + 1, cS)) Then eS(j) = CDate(ev(j + 1, cS))
        End If
        If cE > 0 Then
            If IsDate(ev(j + 1, cE)) Then eE(j) = CDate(ev(j + 1, cE))
        End If
    Next j

    '--- usable rows per firm (firm and its index both traded)
    Dim useRows() As Long, useCnt() As Long
    ReDim useRows(1 To nF, 1 To nR): ReDim useCnt(1 To nF)
    For i = 1 To nF
        If F(i).found Then
            For r = 2 To nR
                If IsNum(ret(r, F(i).colR)) And IsNum(ret(r, F(i).colM)) Then
                    useCnt(i) = useCnt(i) + 1
                    useRows(i, useCnt(i)) = r
                End If
            Next r
        End If
    Next i

    '--- group list (each group + All AI)
    Dim groups As Object: Set groups = CreateObject("Scripting.Dictionary")
    For i = 1 To nF
        If Not groups.Exists(F(i).Grp) Then groups.Add F(i).Grp, 1
    Next i
    groups.Add "All AI", 1

    '================ STEP 2a: MARKET MODEL PER EVENT x FIRM ================
    Dim fit() As FitInfo: ReDim fit(1 To nE, 1 To nF)
    Dim gSig As Object: Set gSig = CreateObject("Scripting.Dictionary")   ' key "event|group"
    Dim k As Long, m As Long, x As Double, y As Double, d As Date, e As Double
    Dim sumX As Double, sumY As Double, sumXX As Double, sumXY As Double, sumYY As Double
    Dim meanX As Double, meanY As Double, covXY As Double, varY As Double, sse As Double
    Dim key As Variant, g As Variant, gName As String, aar As Double

    For j = 1 To nE
        Dim resSum As Object: Set resSum = CreateObject("Scripting.Dictionary")
        Dim resCnt As Object: Set resCnt = CreateObject("Scripting.Dictionary")
        For i = 1 To nF
            fit(j, i).ok = F(i).found
            If Not F(i).found Then fit(j, i).note = "ticker or index not in Returns"
            If fit(j, i).ok Then
                sumX = 0: sumY = 0: sumXX = 0: sumXY = 0: sumYY = 0: m = 0
                For k = 1 To useCnt(i)
                    r = useRows(i, k): d = rowDate(r)
                    If d >= eS(j) And d <= eE(j) Then
                        x = ret(r, F(i).colM): y = ret(r, F(i).colR)
                        m = m + 1
                        sumX = sumX + x: sumY = sumY + y
                        sumXX = sumXX + x * x: sumXY = sumXY + x * y: sumYY = sumYY + y * y
                    End If
                Next k
                If m < minN Then
                    fit(j, i).ok = False: fit(j, i).note = "only " & m & " estimation days"
                Else
                    meanX = sumX / m: meanY = sumY / m
                    fit(j, i).sxx = sumXX - m * meanX * meanX
                    covXY = sumXY - m * meanX * meanY
                    varY = sumYY - m * meanY * meanY
                    fit(j, i).beta = covXY / fit(j, i).sxx
                    fit(j, i).alpha = meanY - fit(j, i).beta * meanX
                    sse = varY - fit(j, i).beta * covXY
                    fit(j, i).sigma = Sqr(sse / (m - 2))
                    fit(j, i).r2 = fit(j, i).beta * covXY / varY
                    fit(j, i).meanM = meanX
                    fit(j, i).nEst = m
                    For k = 1 To useCnt(i)
                        r = useRows(i, k): d = rowDate(r)
                        If d >= eS(j) And d <= eE(j) Then
                            e = ret(r, F(i).colR) - fit(j, i).alpha - fit(j, i).beta * ret(r, F(i).colM)
                            AddRes resSum, resCnt, F(i).Grp & "|" & CLng(d), e
                            If F(i).Grp <> "Control" Then AddRes resSum, resCnt, "All AI|" & CLng(d), e
                        End If
                    Next k
                End If
            End If
        Next i
        ' Brown-Warner: s.d. of the group's daily average residual in THIS event's window
        Dim gS As Object, gSS As Object, gN As Object
        Set gS = CreateObject("Scripting.Dictionary"): Set gSS = CreateObject("Scripting.Dictionary")
        Set gN = CreateObject("Scripting.Dictionary")
        For Each key In resSum.Keys
            gName = Split(key, "|")(0)
            aar = resSum(key) / resCnt(key)
            gS(gName) = gS(gName) + aar
            gSS(gName) = gSS(gName) + aar * aar
            gN(gName) = gN(gName) + 1
        Next key
        For Each g In gS.Keys
            If gN(g) > 2 Then gSig(eId(j) & "|" & g) = Sqr((gSS(g) - gS(g) ^ 2 / gN(g)) / (gN(g) - 1))
        Next g
    Next j

    '--- Params sheet: one row per event x firm
    Dim outP() As Variant: ReDim outP(1 To nE * nF + 1, 1 To 14)
    Dim hp As Variant: hp = Array("Event", "Ticker", "Name", "Group", "Region", "Market index", "Est. start", "Est. end", _
                                  "Est. days", "Alpha", "Beta", "Residual sigma", "R-squared", "Note")
    For c = 1 To 14: outP(1, c) = hp(c - 1): Next c
    Dim nP As Long: nP = 1
    For j = 1 To nE
        For i = 1 To nF
            nP = nP + 1
            outP(nP, 1) = eId(j): outP(nP, 2) = F(i).Ticker: outP(nP, 3) = F(i).FirmName
            outP(nP, 4) = F(i).Grp: outP(nP, 5) = F(i).Region: outP(nP, 6) = F(i).IndexTicker
            outP(nP, 7) = eS(j): outP(nP, 8) = eE(j)
            If fit(j, i).ok Then
                outP(nP, 9) = fit(j, i).nEst: outP(nP, 10) = fit(j, i).alpha: outP(nP, 11) = fit(j, i).beta
                outP(nP, 12) = fit(j, i).sigma: outP(nP, 13) = fit(j, i).r2
            End If
            outP(nP, 14) = fit(j, i).note
        Next i
    Next j
    WriteSheet wb, "Params", outP

    '================ STEP 2b: ABNORMAL RETURNS AND CARs ================
    Dim nTau As Long: nTau = TAU_MAX - TAU_MIN + 1
    Dim arV() As Variant, sarV() As Variant
    ReDim arV(1 To nE, 1 To nF, TAU_MIN To TAU_MAX): ReDim sarV(1 To nE, 1 To nF, TAU_MIN To TAU_MAX)
    Dim carV() As Variant, scarV() As Variant
    ReDim carV(1 To nE, 1 To nF, 1 To N_WIN): ReDim scarV(1 To nE, 1 To nF, 1 To N_WIN)
    Dim day0Used() As Variant: ReDim day0Used(1 To nE, 1 To nF)

    Dim outAR() As Variant: ReDim outAR(1 To nE * nF * nTau + 1, 1 To 11)
    Dim har As Variant: har = Array("Event", "Ticker", "Group", "Region", "Day", "Date", _
                                    "Firm return", "Market return", "Expected return", "AR", "Standardised AR")
    For c = 1 To 11: outAR(1, c) = har(c - 1): Next c
    Dim nAR As Long: nAR = 1

    Dim day0 As Date, p As Long, q As Long, tau As Long, rm As Double, ri As Double, er As Double
    Dim w As Long, L As Long, full As Boolean, sAR As Double, sSAR As Double

    For j = 1 To nE
        For i = 1 To nF
            If fit(j, i).ok Then
                If F(i).Region = "US" Then day0 = d0US(j) Else day0 = d0Asia(j)
                p = 0
                For k = 1 To useCnt(i)
                    If rowDate(useRows(i, k)) >= day0 Then p = k: Exit For
                Next k
                If p > 0 Then
                    day0Used(j, i) = rowDate(useRows(i, p))
                    For tau = TAU_MIN To TAU_MAX
                        q = p + tau
                        If q >= 1 And q <= useCnt(i) Then
                            r = useRows(i, q)
                            ri = ret(r, F(i).colR): rm = ret(r, F(i).colM)
                            er = fit(j, i).alpha + fit(j, i).beta * rm
                            arV(j, i, tau) = ri - er
                            sarV(j, i, tau) = (ri - er) / (fit(j, i).sigma * _
                                Sqr(1 + 1 / fit(j, i).nEst + (rm - fit(j, i).meanM) ^ 2 / fit(j, i).sxx))
                            nAR = nAR + 1
                            outAR(nAR, 1) = eId(j): outAR(nAR, 2) = F(i).Ticker
                            outAR(nAR, 3) = F(i).Grp: outAR(nAR, 4) = F(i).Region
                            outAR(nAR, 5) = tau: outAR(nAR, 6) = rowDate(r)
                            outAR(nAR, 7) = ri: outAR(nAR, 8) = rm: outAR(nAR, 9) = er
                            outAR(nAR, 10) = arV(j, i, tau): outAR(nAR, 11) = sarV(j, i, tau)
                        End If
                    Next tau
                    For w = 1 To N_WIN
                        full = True: sAR = 0: sSAR = 0
                        For tau = winStart(w) To winEnd(w)
                            If IsEmpty(arV(j, i, tau)) Then full = False: Exit For
                            sAR = sAR + arV(j, i, tau): sSAR = sSAR + sarV(j, i, tau)
                        Next tau
                        If full Then
                            L = winEnd(w) - winStart(w) + 1
                            carV(j, i, w) = sAR
                            scarV(j, i, w) = sSAR / Sqr(L)
                        End If
                    Next w
                End If
            End If
        Next i
    Next j
    WriteSheet wb, "AR", TrimRows(outAR, nAR)

    '--- CAR sheet: one row per event x firm (+ regression columns R:U)
    Dim nCol As Long: nCol = 8 + 3 * N_WIN + 4
    Dim outC() As Variant: ReDim outC(1 To nE * nF + 1, 1 To nCol)
    Dim hc As Variant: hc = Array("Event", "Type", "Ticker", "Name", "Group", "Region", "Day 0 used", "Residual sigma")
    For c = 1 To 8: outC(1, c) = hc(c - 1): Next c
    For w = 1 To N_WIN
        outC(1, 8 + 3 * w - 2) = "CAR " & wName(w)
        outC(1, 8 + 3 * w - 1) = "SCAR " & wName(w)
        outC(1, 8 + 3 * w) = "t firm " & wName(w)
    Next w
    outC(1, 18) = "Alpha": outC(1, 19) = "Beta": outC(1, 20) = "Est. days": outC(1, 21) = "Pre-event CAR(-10,-2)"
    Dim nCR As Long: nCR = 1
    Dim pre As Double, preOk As Boolean
    For j = 1 To nE
        For i = 1 To nF
            If fit(j, i).ok And Not IsEmpty(day0Used(j, i)) Then
                nCR = nCR + 1
                outC(nCR, 1) = eId(j): outC(nCR, 2) = eType(j): outC(nCR, 3) = F(i).Ticker
                outC(nCR, 4) = F(i).FirmName: outC(nCR, 5) = F(i).Grp: outC(nCR, 6) = F(i).Region
                outC(nCR, 7) = day0Used(j, i): outC(nCR, 8) = fit(j, i).sigma
                For w = 1 To N_WIN
                    If Not IsEmpty(carV(j, i, w)) Then
                        L = winEnd(w) - winStart(w) + 1
                        outC(nCR, 8 + 3 * w - 2) = carV(j, i, w)
                        outC(nCR, 8 + 3 * w - 1) = scarV(j, i, w)
                        outC(nCR, 8 + 3 * w) = carV(j, i, w) / (fit(j, i).sigma * Sqr(L))
                    End If
                Next w
                outC(nCR, 18) = fit(j, i).alpha: outC(nCR, 19) = fit(j, i).beta: outC(nCR, 20) = fit(j, i).nEst
                pre = 0: preOk = True
                For tau = -10 To -2
                    If IsEmpty(arV(j, i, tau)) Then preOk = False: Exit For
                    pre = pre + arV(j, i, tau)
                Next tau
                If preOk Then outC(nCR, 21) = pre
            End If
        Next i
    Next j
    WriteSheet wb, "CAR", TrimRows(outC, nCR)

    '--- CAAR path
    Dim outPath() As Variant: ReDim outPath(1 To nE * groups.Count * nTau + 1, 1 To 6)
    Dim hpa As Variant: hpa = Array("Event", "Group", "Day", "Firms", "AAR", "CAAR")
    For c = 1 To 6: outPath(1, c) = hpa(c - 1): Next c
    Dim nPa As Long: nPa = 1
    Dim cum As Double, cntF As Long, sumA As Double
    For j = 1 To nE
        For Each g In groups.Keys
            cum = 0
            For tau = TAU_MIN To TAU_MAX
                cntF = 0: sumA = 0
                For i = 1 To nF
                    If InGroup(F(i).Grp, CStr(g)) And fit(j, i).ok Then
                        If Not IsEmpty(arV(j, i, tau)) Then cntF = cntF + 1: sumA = sumA + arV(j, i, tau)
                    End If
                Next i
                If cntF > 0 Then
                    cum = cum + sumA / cntF
                    nPa = nPa + 1
                    outPath(nPa, 1) = eId(j): outPath(nPa, 2) = g: outPath(nPa, 3) = tau
                    outPath(nPa, 4) = cntF: outPath(nPa, 5) = sumA / cntF: outPath(nPa, 6) = cum
                End If
            Next tau
        Next g
    Next j
    WriteSheet wb, "CAAR_path", TrimRows(outPath, nPa)

    '================ STEP 3: SIGNIFICANCE TESTS ================
    Dim outT() As Variant: ReDim outT(1 To nE * groups.Count * N_WIN + 1, 1 To 19)
    Dim ht As Variant
    ht = Array("Event", "Type", "Group", "Window", "Firms (N)", "CAAR", _
               "t (cross-section)", "p", "Patell Z", "p", "BMP t", "p", _
               "% negative", "Sign Z", "p", "Sigma of daily AAR", "t (Brown-Warner)", "p", "Verdict at 5%")
    For c = 1 To 19: outT(1, c) = ht(c - 1): Next c
    Dim nT As Long: nT = 1
    Dim N As Long, sC As Double, sCC As Double, sS As Double, sSS As Double, vP As Double, nNeg As Long
    Dim caar As Double, sdC As Double, mS As Double, sdS As Double, sigKey As String
    Dim tCS As Variant, zP As Variant, tB As Variant, zS As Variant, tBW As Variant

    For j = 1 To nE
        For Each g In groups.Keys
            sigKey = eId(j) & "|" & g
            For w = 1 To N_WIN
                N = 0: sC = 0: sCC = 0: sS = 0: sSS = 0: vP = 0: nNeg = 0
                For i = 1 To nF
                    If fit(j, i).ok And InGroup(F(i).Grp, CStr(g)) Then
                        If Not IsEmpty(carV(j, i, w)) Then
                            N = N + 1
                            sC = sC + carV(j, i, w): sCC = sCC + carV(j, i, w) ^ 2
                            sS = sS + scarV(j, i, w): sSS = sSS + scarV(j, i, w) ^ 2
                            vP = vP + (fit(j, i).nEst - 2) / (fit(j, i).nEst - 4)
                            If carV(j, i, w) < 0 Then nNeg = nNeg + 1
                        End If
                    End If
                Next i
                If N > 0 Then
                    L = winEnd(w) - winStart(w) + 1
                    caar = sC / N
                    tCS = Empty: tB = Empty: tBW = Empty
                    If N >= 2 Then
                        sdC = Sqr(Application.WorksheetFunction.Max(0, (sCC - N * caar ^ 2) / (N - 1)))
                        If sdC > 0 Then tCS = caar / (sdC / Sqr(N))
                        mS = sS / N
                        sdS = Sqr(Application.WorksheetFunction.Max(0, (sSS - N * mS ^ 2) / (N - 1)))
                        If sdS > 0 Then tB = mS / (sdS / Sqr(N))
                    End If
                    zP = sS / Sqr(vP)
                    zS = (nNeg - 0.5 * N) / Sqr(0.25 * N)
                    If gSig.Exists(sigKey) Then tBW = caar / (gSig(sigKey) * Sqr(L))

                    nT = nT + 1
                    outT(nT, 1) = eId(j): outT(nT, 2) = eType(j): outT(nT, 3) = g
                    outT(nT, 4) = wName(w): outT(nT, 5) = N: outT(nT, 6) = caar
                    outT(nT, 7) = tCS: outT(nT, 8) = PT(tCS, N - 1)
                    outT(nT, 9) = zP: outT(nT, 10) = PZ(zP)
                    outT(nT, 11) = tB: outT(nT, 12) = PT(tB, N - 1)
                    outT(nT, 13) = nNeg / N: outT(nT, 14) = zS: outT(nT, 15) = PZ(zS)
                    If gSig.Exists(sigKey) Then outT(nT, 16) = gSig(sigKey)
                    outT(nT, 17) = tBW: outT(nT, 18) = PZ(tBW)
                    outT(nT, 19) = Verdict(outT(nT, 12), outT(nT, 18), caar)
                End If
            Next w
        Next g
    Next j
    WriteSheet wb, "Tests", TrimRows(outT, nT)

    FormatOutputs wb
    Application.Calculation = xlCalculationAutomatic
    Application.ScreenUpdating = True
    MsgBox "Event study finished." & vbCrLf & nE & " events, " & nF & " firms." & vbCrLf & _
           "Check the Note column in Params for event-firm pairs that were skipped.", vbInformation
End Sub

'============================== HELPERS ==============================
Private Function IsNum(v As Variant) As Boolean
    If IsEmpty(v) Or IsError(v) Then IsNum = False Else IsNum = (VarType(v) = vbDouble Or VarType(v) = vbLong Or _
        VarType(v) = vbInteger Or VarType(v) = vbSingle Or VarType(v) = vbCurrency Or VarType(v) = vbDecimal)
End Function

Private Function HeaderCol(arr As Variant, ByVal name As String) As Long
    HeaderCol = FindCol(arr, name)
    If HeaderCol = 0 Then Err.Raise vbObjectError + 1, , "Column '" & name & "' not found"
End Function

Private Function FindCol(arr As Variant, ByVal name As String) As Long
    Dim c As Long
    FindCol = 0
    For c = 1 To UBound(arr, 2)
        If Trim(CStr(arr(1, c))) = name Then FindCol = c: Exit Function
    Next c
End Function

Private Function ReadSetting(wb As Workbook, ByVal name As String) As Variant
    Dim s As Variant, r As Long: s = wb.Worksheets("Settings").UsedRange.Value
    For r = 2 To UBound(s, 1)
        If Trim(CStr(s(r, 1))) = name Then ReadSetting = s(r, 2): Exit Function
    Next r
    Err.Raise vbObjectError + 2, , "Setting '" & name & "' not found"
End Function

Private Sub AddRes(dS As Object, dC As Object, ByVal key As String, ByVal e As Double)
    dS(key) = dS(key) + e
    dC(key) = dC(key) + 1
End Sub

Private Function InGroup(ByVal firmGroup As String, ByVal g As String) As Boolean
    If g = "All AI" Then InGroup = (firmGroup <> "Control") Else InGroup = (firmGroup = g)
End Function

Private Function PT(t As Variant, ByVal df As Long) As Variant
    If IsEmpty(t) Or df < 1 Then PT = Empty Else PT = Application.WorksheetFunction.T_Dist_2T(Abs(t), df)
End Function

Private Function PZ(z As Variant) As Variant
    If IsEmpty(z) Then PZ = Empty Else PZ = 2 * (1 - Application.WorksheetFunction.Norm_S_Dist(Abs(z), True))
End Function

Private Function Verdict(pBMP As Variant, pBW As Variant, ByVal caar As Double) As String
    Dim sig As Boolean
    sig = False
    If Not IsEmpty(pBMP) And Not IsEmpty(pBW) Then sig = (pBMP < 0.05 And pBW < 0.05)
    If sig Then
        If caar < 0 Then Verdict = "Significant fall" Else Verdict = "Significant rise"
    Else
        Verdict = "Not significant"
    End If
End Function

Private Function TrimRows(a As Variant, ByVal nUsed As Long) As Variant
    Dim out() As Variant, r As Long, c As Long
    ReDim out(1 To nUsed, 1 To UBound(a, 2))
    For r = 1 To nUsed
        For c = 1 To UBound(a, 2)
            out(r, c) = a(r, c)
        Next c
    Next r
    TrimRows = out
End Function

Private Sub WriteSheet(wb As Workbook, ByVal name As String, data As Variant)
    Dim ws As Worksheet
    On Error Resume Next
    Set ws = wb.Worksheets(name)
    On Error GoTo 0
    If ws Is Nothing Then
        Set ws = wb.Worksheets.Add(After:=wb.Worksheets(wb.Worksheets.Count))
        ws.name = name
    End If
    If ws.AutoFilterMode Then ws.AutoFilterMode = False
    ws.Cells.Clear
    ws.Range("A1").Resize(UBound(data, 1), UBound(data, 2)).Value = data
    ws.Rows(1).Font.Bold = True
End Sub

Private Sub FormatOutputs(wb As Workbook)
    With wb.Worksheets("Params")
        .Columns("G:H").NumberFormat = "yyyy-mm-dd"
        .Columns("J:J").NumberFormat = "0.0000%": .Columns("K:K").NumberFormat = "0.00"
        .Columns("L:L").NumberFormat = "0.00%": .Columns("M:M").NumberFormat = "0.00"
        .Columns.AutoFit
    End With
    With wb.Worksheets("AR")
        .Columns("F:F").NumberFormat = "yyyy-mm-dd": .Columns("G:J").NumberFormat = "0.00%"
        .Columns("K:K").NumberFormat = "0.00": .Columns.AutoFit
    End With
    With wb.Worksheets("CAR")
        .Columns("G:G").NumberFormat = "yyyy-mm-dd": .Columns("H:H").NumberFormat = "0.00%"
        .Range("I:I,L:L,O:O").NumberFormat = "0.00%"
        .Range("J:K,M:N,P:Q").NumberFormat = "0.00"
        .Columns("R:R").NumberFormat = "0.0000%": .Columns("S:S").NumberFormat = "0.00"
        .Columns("U:U").NumberFormat = "0.00%"
        .Columns.AutoFit
    End With
    With wb.Worksheets("CAAR_path")
        .Columns("E:F").NumberFormat = "0.00%": .Columns.AutoFit
    End With
    With wb.Worksheets("Tests")
        .Columns("F:F").NumberFormat = "0.00%": .Range("G:G,I:I,K:K,N:N,Q:Q").NumberFormat = "0.00"
        .Range("H:H,J:J,L:L,O:O,R:R").NumberFormat = "0.000": .Columns("M:M").NumberFormat = "0%"
        .Columns("P:P").NumberFormat = "0.00%": .Columns.AutoFit
    End With
End Sub
