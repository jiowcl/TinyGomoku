;--------------------------------------------------------------------------------------------
;  Copyright (c) Ji-Feng Tsai. All rights reserved.
;  Code released under the MIT license.
;--------------------------------------------------------------------------------------------

Global Dim board.i(#BOARD_SIZE - 1, #BOARD_SIZE - 1)
Global currentPlayer.i = #PLAYER_BLACK
Global gameOver.i = #False
Global winner.i = #PLAYER_NONE
Global moveCount.i = 0
Global Dim moveX.i(#MAX_MOVES - 1)
Global Dim moveY.i(#MAX_MOVES - 1)
Global Dim movePlayer.i(#MAX_MOVES - 1)

Global hoverX.i, hoverY.i
Global winLineCount.i
Global Dim winLineX.i(#MAX_WIN_POINTS - 1)
Global Dim winLineY.i(#MAX_WIN_POINTS - 1)

Global placeFxAt.i = 0
Global winFxAt.i = 0
Global resultFxAt.i = 0
Global undoFxAt.i = 0
Global undoFxCount.i = 0
Global Dim undoFxX.i(#FX_UNDO_MAX - 1)
Global Dim undoFxY.i(#FX_UNDO_MAX - 1)
Global Dim undoFxPlayer.i(#FX_UNDO_MAX - 1)

Global particleFxAt.i = 0
Global particleCount.i = 0
Global Dim particleX.i(#FX_PARTICLE_MAX - 1)
Global Dim particleY.i(#FX_PARTICLE_MAX - 1)
Global Dim particleVx.i(#FX_PARTICLE_MAX - 1)
Global Dim particleVy.i(#FX_PARTICLE_MAX - 1)
Global Dim particleLife.i(#FX_PARTICLE_MAX - 1)
Global Dim particleColor.i(#FX_PARTICLE_MAX - 1)

Global cellSize.i, padding.i, pieceRadius.i
Global gridLeft.i, gridTop.i, gridRight.i, gridBottom.i
Global canvasW.i = #CANVAS_DEFAULT_W
Global canvasH.i = #CANVAS_DEFAULT_H
Global boardImage.i = -1
Global boardImageW.i, boardImageH.i
Global uiFont.i
Global statusFont.i
Global stbX.i, stbY.i

Global gameMode.i = #MODE_LOCAL
Global myPlayer.i = #PLAYER_NONE
Global aiPlayer.i = #PLAYER_WHITE
Global aiDifficulty.i = #AI_NORMAL
Global aiHumanSide.i = #AI_SIDE_BLACK
Global aiMoveX.i, aiMoveY.i
Global aiPending.i = #False
Global aiPendingAt.i = 0
Global networkConnected.i = #False
Global netConnection.i = 0
Global netClientID.i = 0
Global netRxBuffer.s = ""

Global prefHost.s = "127.0.0.1"
Global prefPort.s = "8765"
Global soundEnabled.i = #True
Global musicEnabled.i = #True
Global musicVolume.i = #MUSIC_VOLUME_DEFAULT
Global musicLoaded.i = #False
Global musicPlaying.i = #False
Global musicPaused.i = #False
Global musicFadeAt.i = 0
Global musicFadeFrom.i = 0

Global soundPath.s = "./Sound/"

; Game record / replay
Global replayActive.i = #False
Global replayAuto.i = #False
Global replayNextAt.i = 0
Global replayShown.i = 0
Global replayStoredCount.i = 0
Global replaySavedMode.i = #MODE_LOCAL
Global replayStoredResult.s = "ongoing"
Global replayStoredMode.s = "local"
Global Dim replayStoreX.i(#MAX_MOVES - 1)
Global Dim replayStoreY.i(#MAX_MOVES - 1)
Global Dim replayStorePlayer.i(#MAX_MOVES - 1)

; Sounds
LoadSound(#SOUND_PUTDOWN_PIECE, soundPath + "100.wav")
LoadSound(#SOUND_PUTDOWN_PIECE_4, soundPath + "101.wav")
LoadSound(#SOUND_COMPLETED_GAME, soundPath + "200.wav")
LoadSound(#SOUND_NET_CONNECTION, soundPath + "201.wav")
