;--------------------------------------------------------------------------------------------
;  Copyright (c) Ji-Feng Tsai. All rights reserved.
;  Code released under the MIT license.
;--------------------------------------------------------------------------------------------

; <summary>
; TryPlaceAt
; Places a stone when rules allow; ignored during .tgk replay review.
; </summary>
; <param name="x">integer</param>
; <param name="y">integer</param>
; <returns>Returns void.</returns>
Procedure TryPlaceAt(x.i, y.i)
  If replayActive
    ProcedureReturn
  EndIf

  If ApplyMove(x, y, #False)
    If gameMode <> #MODE_LOCAL And gameMode <> #MODE_AI And networkConnected
      NetSendLine("MOVE|" + Str(x) + "|" + Str(y))
    EndIf
    
    DrawBoard()

    If gameMode = #MODE_AI And Not gameOver And currentPlayer = aiPlayer
      AiScheduleMove()
    EndIf
  EndIf
EndProcedure

; <summary>
; CanvasGadgetEvent
; </summary>
; <returns>Returns void.</returns>
Procedure CanvasGadgetEvent()
  Protected mx.i, my.i

  Select EventType()
    Case #PB_EventType_MouseMove
      mx = GetGadgetAttribute(#CANVAS, #PB_Canvas_MouseX)
      my = GetGadgetAttribute(#CANVAS, #PB_Canvas_MouseY)
      ScreenToBoard(mx, my)
      
      If stbX <> hoverX Or stbY <> hoverY
        hoverX = stbX
        hoverY = stbY
        
        DrawBoard()
      EndIf

    Case #PB_EventType_MouseLeave
      If hoverX >= 0 Or hoverY >= 0
        hoverX = -1
        hoverY = -1
        
        DrawBoard()
      EndIf

    Case #PB_EventType_LeftButtonUp
      If replayActive
        ProcedureReturn
      EndIf

      If gameOver
        ProcedureReturn
      EndIf
      
      If gameMode = #MODE_AI And currentPlayer = aiPlayer
        ProcedureReturn
      EndIf

      If gameMode <> #MODE_LOCAL And gameMode <> #MODE_AI And Not networkConnected
        ProcedureReturn
      EndIf
      
      mx = GetGadgetAttribute(#CANVAS, #PB_Canvas_MouseX)
      my = GetGadgetAttribute(#CANVAS, #PB_Canvas_MouseY)
      ScreenToBoard(mx, my)
      
      If stbX >= 0 And stbY >= 0
        TryPlaceAt(stbX, stbY)
      EndIf
  EndSelect
EndProcedure

; IDE Options = PureBasic 6.40 (Windows - x64)
; CursorPosition = 68
; FirstLine = 22
; Folding = -
; Optimizer
; EnableAsm
; EnableXP
; DPIAware
; EnableOnError
; DisableDebugger
; CompileSourceDirectory