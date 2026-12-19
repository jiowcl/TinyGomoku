;--------------------------------------------------------------------------------------------
;  Copyright (c) Ji-Feng Tsai. All rights reserved.
;  Code released under the MIT license.
;--------------------------------------------------------------------------------------------

; Game record (save) and step-by-step replay for finished or in-progress games.
; File format: plain-text .tgk (TinyGomoku game) with a short header and one move per line.

; <summary>
; RecordModeTag
; Maps the active gameMode to a stable string stored in .tgk files.
; </summary>
; <returns>Returns string.</returns>
Procedure.s RecordModeTag()
  Select gameMode
    Case #MODE_HOST
      ProcedureReturn "host"
    Case #MODE_CLIENT
      ProcedureReturn "client"
    Case #MODE_AI
      ProcedureReturn "ai"
    Default
      ProcedureReturn "local"
  EndSelect
EndProcedure

; <summary>
; RecordResultTag
; Describes the current outcome for the record header (ongoing if still playing).
; </summary>
; <returns>Returns string.</returns>
Procedure.s RecordResultTag()
  If Not gameOver
    ProcedureReturn "ongoing"
  EndIf

  If winner = #PLAYER_BLACK
    ProcedureReturn "black"
  EndIf

  If winner = #PLAYER_WHITE
    ProcedureReturn "white"
  EndIf

  ProcedureReturn "draw"
EndProcedure

; <summary>
; RecordDefaultFileName
; Suggested save name beside the executable (user may pick another path).
; </summary>
; <returns>Returns string.</returns>
Procedure.s RecordDefaultFileName()
  Protected stamp.s
  stamp = FormatDate("%yyyy%mm%dd_%hh%ii%ss", Date())
  ProcedureReturn GetPathPart(ProgramFilename()) + "TinyGomoku_" + stamp + ".tgk"
EndProcedure

; <summary>
; SetReplayToolbarEnabled
; Shows replay transport buttons and hides normal save/open while reviewing a game.
; </summary>
; <param name="replayOn">integer (#True / #False)</param>
; <returns>Returns void.</returns>
Procedure SetReplayToolbarEnabled(replayOn.i)
  Protected disPlay.i
  Protected disReplay.i

  If replayOn
    disPlay = 1
    disReplay = 0
  Else
    disPlay = 0
    disReplay = 1
  EndIf

  DisableGadget(#BTN_SAVE_RECORD, disPlay)
  DisableGadget(#BTN_OPEN_REPLAY, disPlay)
  DisableGadget(#BTN_RESTART, disPlay)
  DisableGadget(#BTN_UNDO, disPlay)
  DisableGadget(#BTN_LOCAL, disPlay)
  DisableGadget(#BTN_AI, disPlay)
  DisableGadget(#CMB_AI_DIFF, disPlay)
  DisableGadget(#CMB_AI_SIDE, disPlay)
  DisableGadget(#BTN_HOST, disPlay)
  DisableGadget(#BTN_JOIN, disPlay)
  DisableGadget(#STR_HOST, disPlay)
  DisableGadget(#STR_PORT, disPlay)

  DisableGadget(#BTN_REPLAY_PREV, disReplay)
  DisableGadget(#BTN_REPLAY_PLAY, disReplay)
  DisableGadget(#BTN_REPLAY_NEXT, disReplay)
  DisableGadget(#BTN_REPLAY_END, disReplay)
  DisableGadget(#BTN_REPLAY_EXIT, disReplay)
EndProcedure

; <summary>
; ReplayUpdateStatusLabel
; Status text while replayActive; includes move index and optional autoplay hint.
; </summary>
; <returns>Returns void.</returns>
Procedure ReplayUpdateStatusLabel()
  Protected msg.s

  If Not replayActive
    ProcedureReturn
  EndIf

  msg = "Replay: " + Str(replayShown) + " / " + Str(replayStoredCount)

  If replayShown >= replayStoredCount And replayStoredResult <> "ongoing"
    msg + " — " + replayStoredResult
  EndIf

  If replayAuto
    msg + " (auto)"
  EndIf

  SetGadgetText(#LBL_STATUS, msg)
EndProcedure

; <summary>
; ReplayClearBoardState
; Resets stones and move list before rebuilding a replay position.
; </summary>
; <returns>Returns void.</returns>
Procedure ReplayClearBoardState()
  Protected x.i, y.i

  For y = 0 To #BOARD_SIZE - 1
    For x = 0 To #BOARD_SIZE - 1
      board(x, y) = #PLAYER_NONE
    Next
  Next

  moveCount = 0
  gameOver = #False
  winner = #PLAYER_NONE
  winLineCount = 0
  winFxAt = 0
  resultFxAt = 0
  placeFxAt = 0
  ClearUndoFx()
  ClearParticleFx()
  currentPlayer = #PLAYER_BLACK
EndProcedure

; <summary>
; ReplaySetShown
; Rebuilds the board to show exactly the first moveCount moves from replay storage.
; Triggers place animation on the newest stone when animateNew is #True.
; </summary>
; <param name="shown">integer</param>
; <param name="animateNew">integer</param>
; <returns>Returns void.</returns>
Procedure ReplaySetShown(shown.i, animateNew.i)
  Protected i.i, x.i, y.i, p.i

  If shown < 0
    shown = 0
  EndIf

  If shown > replayStoredCount
    shown = replayStoredCount
  EndIf

  ReplayClearBoardState()

  For i = 0 To shown - 1
    x = replayStoreX(i)
    y = replayStoreY(i)
    p = replayStorePlayer(i)
    board(x, y) = p
    moveX(moveCount) = x
    moveY(moveCount) = y
    movePlayer(moveCount) = p
    moveCount + 1
  Next

  replayShown = shown

  If shown > 0
    ; Last move resolves turn and end state for display.
    p = replayStorePlayer(shown - 1)
    x = replayStoreX(shown - 1)
    y = replayStoreY(shown - 1)

    If CheckWin(x, y, p)
      ApplyGameEndVisual(p, #False)
    ElseIf shown = replayStoredCount And replayStoredResult = "draw"
      ApplyGameEndVisual(#PLAYER_NONE, #True)
    ElseIf shown = replayStoredCount And replayStoredResult = "black"
      ApplyGameEndVisual(#PLAYER_BLACK, #False)
    ElseIf shown = replayStoredCount And replayStoredResult = "white"
      ApplyGameEndVisual(#PLAYER_WHITE, #False)
    ElseIf shown = replayStoredCount And CheckDraw()
      ApplyGameEndVisual(#PLAYER_NONE, #True)
    Else
      If p = #PLAYER_BLACK
        currentPlayer = #PLAYER_WHITE
      Else
        currentPlayer = #PLAYER_BLACK
      EndIf
    EndIf

    If animateNew
      placeFxAt = ElapsedMilliseconds()
    EndIf
  EndIf

  ReplayUpdateStatusLabel()
EndProcedure

; <summary>
; RecordCanUseFiles
; Blocks save/load while connected online (avoid desync with live peer).
; </summary>
; <returns>Returns bool.</returns>
Procedure.b RecordCanUseFiles()
  If gameMode = #MODE_HOST Or gameMode = #MODE_CLIENT
    If networkConnected
      MessageRequester("Game Record", "Disconnect from the network game before saving or replaying a file.", 0)
      ProcedureReturn #False
    EndIf
  EndIf

  ProcedureReturn #True
EndProcedure

; <summary>
; SaveGameRecord
; Writes the current move history and metadata to a user-selected .tgk file.
; </summary>
; <returns>Returns void.</returns>
Procedure SaveGameRecord()
  Protected path.s, i.i, fh.i

  If Not RecordCanUseFiles()
    ProcedureReturn
  EndIf

  If moveCount = 0
    MessageRequester("Game Record", "No moves on the board yet.", 0)
    ProcedureReturn
  EndIf

  path = SaveFileRequester("Save Game Record", RecordDefaultFileName(),
                           "TinyGomoku Record (*.tgk)|*.tgk|All Files (*.*)|*.*", 0)

  If path = ""
    ProcedureReturn
  EndIf

  fh = CreateFile(#PB_Any, path)
  If fh = 0
    MessageRequester("Game Record", "Could not create file:" + #CRLF$ + path, 0)
    ProcedureReturn
  EndIf

  WriteStringN(fh, "; TinyGomoku game record — UTF-8")
  WriteStringN(fh, "format=" + #RECORD_FORMAT$)
  WriteStringN(fh, "app=" + #APP_VERSION$)
  WriteStringN(fh, "mode=" + RecordModeTag())
  If gameMode = #MODE_AI
    WriteStringN(fh, "ai_diff=" + Str(aiDifficulty))
    WriteStringN(fh, "ai_side=" + Str(aiHumanSide))
  EndIf
  WriteStringN(fh, "result=" + RecordResultTag())
  WriteStringN(fh, "moves=" + Str(moveCount))
  WriteStringN(fh, "---")

  For i = 0 To moveCount - 1
    WriteStringN(fh, Str(moveX(i)) + "," + Str(moveY(i)) + "," + Str(movePlayer(i)))
  Next

  CloseFile(fh)
EndProcedure

; <summary>
; ParseRecordPlayer
; Accepts B/W shorthand or numeric #PLAYER_BLACK / #PLAYER_WHITE.
; </summary>
; <param name="token">string</param>
; <returns>Returns integer player id or #PLAYER_NONE.</returns>
Procedure.i ParseRecordPlayer(token.s)
  Protected t.s = LCase(Trim(token))
  Protected v.i

  If t = "b" Or t = "black"
    ProcedureReturn #PLAYER_BLACK
  EndIf

  If t = "w" Or t = "white"
    ProcedureReturn #PLAYER_WHITE
  EndIf

  v = Val(token)
  If v = #PLAYER_BLACK Or v = #PLAYER_WHITE
    ProcedureReturn v
  EndIf

  ProcedureReturn #PLAYER_NONE
EndProcedure

; <summary>
; LoadGameRecordFromFile
; Parses a .tgk file into replayStore* buffers; does not enter replay mode.
; </summary>
; <param name="path">string</param>
; <returns>Returns bool.</returns>
Procedure.b LoadGameRecordFromFile(path.s)
  Protected fh.i, line.s, section.i, parts.i
  Protected x.i, y.i, p.i, field.s

  replayStoredCount = 0
  replayStoredResult = "ongoing"
  replayStoredMode = "local"

  fh = ReadFile(#PB_Any, path)
  If fh = 0
    MessageRequester("Game Record", "Could not open file:" + #CRLF$ + path, 0)
    ProcedureReturn #False
  EndIf

  section = 0

  While Not Eof(fh)
    line = Trim(ReadString(fh))
    If line = "" Or Left(line, 1) = ";"
      Continue
    EndIf

    If line = "---"
      section = 1
      Continue
    EndIf

    If section = 0
      field = StringField(line, 1, "=")
      If field = "result"
        replayStoredResult = LCase(Trim(StringField(line, 2, "=")))
      ElseIf field = "mode"
        replayStoredMode = LCase(Trim(StringField(line, 2, "=")))
      EndIf
      Continue
    EndIf

    ; Move line: x,y,player
    If FindString(line, ",") = 0
      x = Val(StringField(line, 1, "|"))
      y = Val(StringField(line, 2, "|"))
      p = ParseRecordPlayer(StringField(line, 3, "|"))
    Else
      x = Val(StringField(line, 1, ","))
      y = Val(StringField(line, 2, ","))
      p = ParseRecordPlayer(StringField(line, 3, ","))
    EndIf

    If x < 0 Or x >= #BOARD_SIZE Or y < 0 Or y >= #BOARD_SIZE
      Continue
    EndIf

    If p = #PLAYER_NONE
      Continue
    EndIf

    If replayStoredCount >= #MAX_MOVES
      Break
    EndIf

    replayStoreX(replayStoredCount) = x
    replayStoreY(replayStoredCount) = y
    replayStorePlayer(replayStoredCount) = p
    replayStoredCount + 1
  Wend

  CloseFile(fh)

  If replayStoredCount = 0
    MessageRequester("Game Record", "No valid moves found in this file.", 0)
    ProcedureReturn #False
  EndIf

  ProcedureReturn #True
EndProcedure

; <summary>
; StopReplay
; Leaves replay mode and restores the previous game mode controls.
; </summary>
; <returns>Returns void.</returns>
Procedure StopReplay()
  If Not replayActive
    ProcedureReturn
  EndIf

  replayActive = #False
  replayAuto = #False
  replayNextAt = 0
  SetReplayToolbarEnabled(#False)
  gameMode = replaySavedMode
  InitBoard()
  UpdateStatus()
  SetGadgetText(#LBL_NET, "Two-Player Battle in this Game")
  If gameMode = #MODE_AI
    AiUpdateModeLabel()
    AiEnsureTurn()
  EndIf
EndProcedure

; <summary>
; StartReplayFromFile
; Opens a record and begins review at move zero (empty board).
; </summary>
; <param name="path">string</param>
; <returns>Returns void.</returns>
Procedure StartReplayFromFile(path.s)
  If Not LoadGameRecordFromFile(path)
    ProcedureReturn
  EndIf

  AiCancelPending()
  replaySavedMode = gameMode
  replayActive = #True
  replayAuto = #False
  replayNextAt = 0
  gameMode = #MODE_LOCAL
  SetReplayToolbarEnabled(#True)
  SetGadgetText(#LBL_NET, "Reviewing: " + GetFilePart(path))
  ReplaySetShown(0, #False)
  DrawBoard()
EndProcedure

; <summary>
; OpenGameReplay
; File picker then enters replay mode.
; </summary>
; <returns>Returns void.</returns>
Procedure OpenGameReplay()
  Protected path.s

  If Not RecordCanUseFiles()
    ProcedureReturn
  EndIf

  path = OpenFileRequester("Open Game Replay", "",
                           "TinyGomoku Record (*.tgk)|*.tgk|All Files (*.*)|*.*", 0)
  If path = ""
    ProcedureReturn
  EndIf

  StartReplayFromFile(path)
EndProcedure

; <summary>
; ReplayStepForward
; Shows one more move; respects place animation when not in auto mode.
; </summary>
; <returns>Returns void.</returns>
Procedure ReplayStepForward()
  If Not replayActive Or replayShown >= replayStoredCount
    ProcedureReturn
  EndIf

  If replayAuto = #False And PlaceFxLinear() < 100
    ProcedureReturn
  EndIf

  ReplaySetShown(replayShown + 1, #True)
  DrawBoard()
EndProcedure

; <summary>
; ReplayStepBack
; Hides the latest move.
; </summary>
; <returns>Returns void.</returns>
Procedure ReplayStepBack()
  If Not replayActive Or replayShown <= 0
    ProcedureReturn
  EndIf

  replayAuto = #False
  ReplaySetShown(replayShown - 1, #False)
  DrawBoard()
EndProcedure

; <summary>
; ReplayGoEnd
; Jumps to the full recorded game (shows final result overlay when applicable).
; </summary>
; <returns>Returns void.</returns>
Procedure ReplayGoEnd()
  If Not replayActive
    ProcedureReturn
  EndIf

  replayAuto = #False
  ReplaySetShown(replayStoredCount, #False)
  DrawBoard()
EndProcedure

; <summary>
; ReplayToggleAuto
; Starts or stops timed forward stepping through the record.
; </summary>
; <returns>Returns void.</returns>
Procedure ReplayToggleAuto()
  If Not replayActive
    ProcedureReturn
  EndIf

  If replayAuto
    replayAuto = #False
    SetGadgetText(#BTN_REPLAY_PLAY, "Play")
    ReplayUpdateStatusLabel()
  Else
    If replayShown >= replayStoredCount
      ReplaySetShown(0, #False)
      DrawBoard()
    EndIf

    replayAuto = #True
    replayNextAt = ElapsedMilliseconds() + #REPLAY_STEP_MS
    SetGadgetText(#BTN_REPLAY_PLAY, "Pause")
    ReplayUpdateStatusLabel()
  EndIf
EndProcedure

; <summary>
; ReplayPoll
; Called from the main loop; advances autoplay when the place animation is idle.
; </summary>
; <returns>Returns void.</returns>
Procedure ReplayPoll()
  If Not replayActive Or replayAuto = #False
    ProcedureReturn
  EndIf

  If PlaceFxLinear() < 100
    ProcedureReturn
  EndIf

  If replayShown >= replayStoredCount
    replayAuto = #False
    SetGadgetText(#BTN_REPLAY_PLAY, "Play")
    ReplayUpdateStatusLabel()
    ProcedureReturn
  EndIf

  If ElapsedMilliseconds() < replayNextAt
    ProcedureReturn
  EndIf

  ReplaySetShown(replayShown + 1, #True)
  replayNextAt = ElapsedMilliseconds() + #REPLAY_STEP_MS
  DrawBoard()

  If replayShown >= replayStoredCount
    replayAuto = #False
    SetGadgetText(#BTN_REPLAY_PLAY, "Play")
    ReplayUpdateStatusLabel()
  EndIf
EndProcedure

; IDE Options = PureBasic 6.40 (Windows - x64)
; CursorPosition = 1
; Folding = -
; Optimizer
; EnableAsm
; EnableXP
; DPIAware
; EnableOnError
; DisableDebugger
; CompileSourceDirectory