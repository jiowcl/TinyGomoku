;--------------------------------------------------------------------------------------------
;  Copyright (c) Ji-Feng Tsai. All rights reserved.
;  Code released under the MIT license.
;--------------------------------------------------------------------------------------------

EnableExplicit

CompilerIf #PB_Compiler_Unicode = 0
  CompilerError "Enable Unicode in Compiler menu, and save this file as UTF-8 with BOM."
CompilerEndIf

If InitSound() = 0
  MessageRequester("Error", "Sound System is not Available",  0)
  
  End
EndIf

RandomSeed(ElapsedMilliseconds())

IncludeFile "./Core/Enums.pbi"
IncludeFile "./Core/Globals.pbi"
IncludeFile "./Core/Helpers.pbi"
IncludeFile "./Core/Board.pbi"
IncludeFile "./Core/Drawing.pbi"
IncludeFile "./Core/Music.pbi"
IncludeFile "./Core/Network.pbi"
IncludeFile "./Core/AI.pbi"
IncludeFile "./Core/Record.pbi"
IncludeFile "./Core/Input.pbi"

; Ui
If OpenWindow(#WIN_MAIN, #PB_Ignore, #PB_Ignore, 580, 854, "TinyGomoku " + #APP_VERSION$ + " by Jiowcl", #PB_Window_SystemMenu | #PB_Window_MinimizeGadget | #PB_Window_ScreenCentered)
  CanvasGadget(#CANVAS, 15, 15, canvasW, canvasH)
  
  TextGadget(#LBL_NET, 15, 575, 550, 20, "Two-Player Battle in this Game")
  ButtonGadget(#BTN_LOCAL, 15, 600, 70, 30, "Local")
  ButtonGadget(#BTN_AI, 90, 600, 70, 30, "vs AI")
  ComboBoxGadget(#CMB_AI_DIFF, 165, 600, 70, 30)
  AddGadgetItem(#CMB_AI_DIFF, -1, "Easy")
  AddGadgetItem(#CMB_AI_DIFF, -1, "Normal")
  AddGadgetItem(#CMB_AI_DIFF, -1, "Hard")
  SetGadgetState(#CMB_AI_DIFF, #AI_NORMAL)
  ComboBoxGadget(#CMB_AI_SIDE, 240, 600, 75, 30)
  AddGadgetItem(#CMB_AI_SIDE, -1, "Black")
  AddGadgetItem(#CMB_AI_SIDE, -1, "White")
  SetGadgetState(#CMB_AI_SIDE, #AI_SIDE_BLACK)
  
  TextGadget(#PB_Any, 325, 608, 25, 20, "IP:")
  StringGadget(#STR_HOST, 350, 600, 105, 24, "127.0.0.1")
  TextGadget(#PB_Any, 460, 608, 30, 24, "Port:")
  StringGadget(#STR_PORT, 495, 600, 70, 24, Str(#NET_PORT_DEFAULT))
  
  ButtonGadget(#BTN_HOST, 15, 634, 270, 30, "Create a Room")
  ButtonGadget(#BTN_JOIN, 295, 634, 270, 30, "Join Room")
  
  ButtonGadget(#BTN_SAVE_RECORD, 15, 668, 135, 30, "Save Game")
  ButtonGadget(#BTN_OPEN_REPLAY, 155, 668, 135, 30, "Open Replay")
  ButtonGadget(#BTN_REPLAY_PREV, 295, 668, 55, 30, "Prev")
  ButtonGadget(#BTN_REPLAY_PLAY, 355, 668, 55, 30, "Play")
  ButtonGadget(#BTN_REPLAY_NEXT, 415, 668, 55, 30, "Next")
  ButtonGadget(#BTN_REPLAY_END, 475, 668, 40, 30, "End")
  ButtonGadget(#BTN_REPLAY_EXIT, 520, 668, 45, 30, "Done")

  ButtonGadget(#BTN_RESTART, 15, 706, 270, 35, "Restart")
  ButtonGadget(#BTN_UNDO, 295, 706, 270, 35, "Back a Move")

  CheckBoxGadget(#CHK_SOUND, 15, 750, 90, 24, "Sound")
  SetGadgetState(#CHK_SOUND, #True)
  CheckBoxGadget(#CHK_MUSIC, 110, 750, 90, 24, "Music")
  SetGadgetState(#CHK_MUSIC, #True)
  TextGadget(#LBL_VERSION, 400, 752, 165, 20, "v" + #APP_VERSION$, #PB_Text_Right)

  TextGadget(#LBL_STATUS, 15, 788, 550, 30, "", #PB_Text_Center)
  
  LoadUIFont()
  InitBgm()
  LoadAiPrefs()
  ApplyAiPrefsToUi()
  SyncCanvasSize()
  BindGadgetEvent(#CANVAS, @CanvasGadgetEvent())
  SetReplayToolbarEnabled(#False)

  InitBoard()
  DrawBoard()
  StartBgm()
  
  ; Ui Event
  Repeat
    NetPoll()
    AiPoll()
    ReplayPoll()
    EffectsTick()
    MusicTick()
  
    Select WaitWindowEvent(10)
      Case #PB_Event_CloseWindow
        Break
  
      Case #PB_Event_Gadget
        Select EventGadget()
          Case #BTN_LOCAL
            NetStartLocal()

          Case #BTN_AI
            AiStartGame()

          Case #CMB_AI_DIFF
            AiSyncDifficultyFromUi()
            If gameMode = #MODE_AI
              AiUpdateModeLabel()
            EndIf

          Case #CMB_AI_SIDE
            AiSyncSideFromUi()
            If gameMode = #MODE_AI
              SetGadgetText(#LBL_NET, "Side preference: " + GetGadgetText(#CMB_AI_SIDE) + " (Restart to apply) — " + AiDifficultyName(aiDifficulty))
            EndIf

          Case #CHK_SOUND
            soundEnabled = GetGadgetState(#CHK_SOUND)
            SaveAiPrefs()

          Case #CHK_MUSIC
            If musicLoaded
              musicEnabled = GetGadgetState(#CHK_MUSIC)
              SaveAiPrefs()
              If musicEnabled
                If gameOver
                  ; Stay silent until Restart / new game.
                Else
                  StartBgm()
                EndIf
              Else
                StopBgm()
              EndIf
            EndIf
  
          Case #BTN_HOST
            SaveAiPrefs()
            NetStartHost()
  
          Case #BTN_JOIN
            SaveAiPrefs()
            NetJoinHost()
  
          Case #BTN_RESTART
            AiCancelPending()
            If gameMode = #MODE_AI
              AiSyncDifficultyFromUi()
              AiSyncSideFromUi()
              AiApplySideSettings()
            EndIf
            InitBoard()
            DrawBoard()
            If gameMode = #MODE_AI
              AiUpdateModeLabel()
              UpdateStatus()
              AiEnsureTurn()
            EndIf
            
            If gameMode <> #MODE_LOCAL And gameMode <> #MODE_AI And networkConnected
              NetSendLine("RESET")
            EndIf
  
          Case #BTN_UNDO
            UndoMove()
            DrawBoard()

          Case #BTN_SAVE_RECORD
            SaveGameRecord()

          Case #BTN_OPEN_REPLAY
            OpenGameReplay()
            DrawBoard()

          Case #BTN_REPLAY_PREV
            ReplayStepBack()
            DrawBoard()

          Case #BTN_REPLAY_PLAY
            ReplayToggleAuto()

          Case #BTN_REPLAY_NEXT
            ReplayStepForward()
            DrawBoard()

          Case #BTN_REPLAY_END
            ReplayGoEnd()
            DrawBoard()

          Case #BTN_REPLAY_EXIT
            StopReplay()
            DrawBoard()
        EndSelect
    EndSelect
  ForEver
  
  SaveAiPrefs()
  FreeBgm()
  NetDisconnect()
  
  If boardImage <> -1
    FreeImage(boardImage)
  EndIf
  
  If uiFont
    FreeFont(uiFont)
  EndIf
  
  If statusFont
    FreeFont(statusFont)
  EndIf
  
  CloseWindow(#WIN_MAIN)
EndIf
