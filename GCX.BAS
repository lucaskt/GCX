'Makes memory allocation Dynamic.
'$DYNAMIC

'Makes all symbols (Variable, Constants and Functions) starting with letters
'B, D, I, K or S default as integer.
DEFINT B, D, I, K, S

'Includes files necessary for program to run.
'$INCLUDE: 'INCS\KEYB.BAS'
'$INCLUDE: 'INCS\PIT.BAS'
'$INCLUDE: 'INCS\PLOT.BAS'
'$INCLUDE: 'INCS\STRUCT.BAS'

'Routines used in game.
DECLARE SUB APPLYFRICTION (iShip AS INTEGER)
DECLARE SUB BMPSAVE (Filename$)
DECLARE SUB DRAWBOX (X1 AS INTEGER, Y1 AS INTEGER, X2 AS INTEGER, Y2 AS INTEGER, C AS INTEGER, bFilled AS INTEGER)
DECLARE SUB DRAWHUD ()
DECLARE SUB DRAWLIVES (iLives AS INTEGER)
DECLARE SUB DRAWSCORE (lScore AS LONG)
DECLARE SUB DRAWSHIPS (iEnemyCount AS INTEGER)
DECLARE SUB DRAWSHOTS (iShotCount AS INTEGER)
DECLARE SUB DRAWSTARS (iStarCount AS INTEGER)
DECLARE SUB DRAWTEXT (X AS INTEGER, Y AS INTEGER, C AS INTEGER, Text AS STRING)
DECLARE SUB HALLFAME (lScore AS LONG)
DECLARE SUB INITGAME ()
DECLARE SUB INITGRAPHICS ()
DECLARE SUB INITENEMYCLASSES ()
DECLARE SUB MOVE (iShip AS INTEGER, dDir AS INTEGER, iCost AS INTEGER)
DECLARE SUB RANDOMEVENT ()
DECLARE SUB SHIPCREATE ()
DECLARE SUB SHOOT (iShip AS INTEGER, iShot AS INTEGER)
DECLARE SUB STARCREATE (C AS INTEGER, bYSpread AS INTEGER)
DECLARE SUB UPDATESCORE (lScore AS LONG, iLives AS INTEGER)
DECLARE SUB UPDATESHIP (ShipIndex AS INTEGER)
DECLARE SUB UPDATESHIPS (iEnemyCount AS INTEGER, iLives AS INTEGER)
DECLARE SUB UPDATESHOTS (iShotCount AS INTEGER, iEnemyCount AS INTEGER, lScore AS LONG)
DECLARE SUB UPDATESTARS (iStarCount AS INTEGER)

DECLARE FUNCTION CANFIRE% (iShip AS INTEGER)
DECLARE FUNCTION COLLISION% (Shot AS ANY, Ship AS ANY)
DECLARE FUNCTION IIF% (Condition AS INTEGER, TrueVal AS INTEGER, FalseVal AS INTEGER)
DECLARE FUNCTION MAINMENU% ()
DECLARE FUNCTION RUNGAME& ()

'Base path to resource files.
CONST BasePath$ = "Data\"

'Boolean constants for use in game.
CONST bTRUE = -1
CONST bFALSE = 0

'Direction constants for shots.
CONST dDOWN = 1
CONST dUP = -1
CONST dLEFT = -1
CONST dRIGHT = 1

'Maximum limits of objects on screen.
CONST iMAXENEMY = 6
CONST iMAXSTARS = 100
CONST iMINSTARS = 75
CONST iMAXSHOTS = 100

'Possible State of ships.
CONST sNORMAL = 0
CONST sEXPLO1 = 1
CONST sEXPLO2 = 3
CONST sUNEXST = 5

'Game Speed Constants
CONST TICKHZ = 60
CONST TARGETFPS = 30

'"Makes numbers more random".
RANDOMIZE TIMER

'Graphical arrays used.
DIM Pal(255)      AS LONG
DIM Effect(64, 9) AS LONG
DIM MaskSp(64, 2) AS LONG
DIM Sprite(64, 2) AS LONG

'Elements count in the game.
DIM iEnemyCount AS INTEGER
DIM iShotCount  AS INTEGER
DIM iStarCount  AS INTEGER

'Data used by game.
DIM Cost(2)             AS EnergyCostsType
DIM EnemyClass(1)       AS EnemyShipClassType
DIM Ship(iMAXENEMY)     AS ShipType
DIM Shot(iMAXSHOTS - 1) AS ShotType
DIM Star(iMAXSTARS - 1) AS StarType

DIM iDebugMode AS INTEGER
iDebugMode = bFALSE

'Lines to check out how much more free memory the program can use
'PRINT "Size of next free block:"; FRE(0)
'PRINT "Largest Array: "; FRE(-1)
'PRINT "Unused Stack Space Available: "; FRE(-2)
'PRINT "Free string storage space: "; FRE("")
'SYSTEM

'Initializes graphical mode and clears screen.
SCREEN 13
CLS

'Installs keyboard library and initializes graphics.
INSTALLKEYB
INITTIMER
INITGRAPHICS
INITENEMYCLASSES

'Lines to show game sprites (had to check indexes a lot during development).
'FOR i = 0 TO 9
'    PUT (i * 16, 0), Effect(0, i)
'NEXT i
'FOR i = 0 TO 3
'    PUT (i * 16 + 48, 16), MaskSp(0, i)
'    PUT (i * 16, 16), Sprite(0, i)
'NEXT i
'SYSTEM

'Main menu loop, calls MainMenu function and reads output, if 0 starts the
'game, if 1 enters game options and if 2 exits program.
DIM iOption AS INTEGER
DIM lScore  AS LONG
DO
    iOption = MAINMENU
    SELECT CASE iOption
    CASE 0
        CLRSCR 0
        lScore = RUNGAME
        HALLFAME lScore

    CASE 1
        HALLFAME 0

    CASE ELSE
        EXIT DO
    END SELECT
LOOP

'Clean-up before leaving program
RESTORETIMER
UNINSTALLKEYB
SCREEN 0
WIDTH 80, 50

'Thanking message
PRINT "Thank you for playing Galactic Cruise X!"
SYSTEM

REM $STATIC
SUB APPLYFRICTION (iShip AS INTEGER)

    SHARED Ship() AS ShipType

    IF Ship(iShip).Speed > 0 THEN
        Ship(iShip).Speed = Ship(iShip).Speed - Ship(iShip).Friction
        IF Ship(iShip).Speed < 0 THEN Ship(iShip).Speed = 0
    ELSEIF Ship(iShip).Speed < 0 THEN
        Ship(iShip).Speed = Ship(iShip).Speed + Ship(iShip).Friction
        IF Ship(iShip).Speed > 0 THEN Ship(iShip).Speed = 0
    END IF

END SUB

FUNCTION CANFIRE% (iShip AS INTEGER)
    SHARED Cost() AS EnergyCostsType
    SHARED Ship() AS ShipType
    SHARED iShotCount AS INTEGER

    IF (Ship(iShip).State = sNORMAL) AND (Ship(iShip).CooldownTimer = 0) AND (Ship(iShip).Energy >= Cost(Ship(iShip).ShipType + 1).Shot) AND (iShotCount < iMAXSHOTS) THEN
        CANFIRE% = bTRUE
    ELSE
        CANFIRE% = bFALSE
    END IF
END FUNCTION

'This rountine checks for collisions between shots and ships, if collision
'has ocurred it returns bTRUE == -1, if not it returns bFALSE == 0.
FUNCTION COLLISION% (Shot AS ShotType, Ship AS ShipType)

    'Initializes return value to bFALSE == 0.
    COLLISION% = bFALSE

    'As horizontal conditions for shots going in either direction are the same and
    'would have to be coded twice, I just did it once before direction checking.
    IF (((Ship.Position.X + Ship.Boundaries.Right) >= (Shot.Position.X + Shot.Boundaries.Left)) AND ((Ship.Position.X + Ship.Boundaries.Left) <= (Shot.Position.X + Shot.Boundaries.Right))) THEN

        'Do vertical collision checking based on shot's direction, return
        'bTRUE == -1 in case collision is detected
        IF (Shot.Direction = dUP) THEN
            IF ((Ship.Position.Y + Ship.Boundaries.Bottom) >= (Shot.Position.Y + Shot.Boundaries.Top)) THEN COLLISION% = bTRUE
        ELSE
            IF ((Ship.Position.Y + Ship.Boundaries.Top) <= (Shot.Position.Y + Shot.Boundaries.Bottom)) THEN COLLISION% = bTRUE
        END IF

    END IF

END FUNCTION

SUB DRAWBOX (X1 AS INTEGER, Y1 AS INTEGER, X2 AS INTEGER, Y2 AS INTEGER, C AS INTEGER, bFilled AS INTEGER)
    DIM Y AS INTEGER
    IF bFilled THEN
        FOR Y = Y1 TO Y2
            HLINE X1, X2, Y, C
        NEXT Y
    ELSE
        HLINE X1, X2, Y1, C
        HLINE X1, X2, Y2, C
        VLINE X1, Y1, Y2, C
        VLINE X2, Y1, Y2, C
    END IF
END SUB

SUB DRAWHUD
    SHARED Ship() AS ShipType
    SHARED iDebugMode AS INTEGER
    DIM dE AS INTEGER

    'Clear screen and paint it gray.
    DRAWBOX 0, 0, 319, 5, 22, bTRUE
    DRAWBOX 0, 178, 319, 199, 22, bTRUE

    'Draw upper silver borders.
    HLINE 0, 319, 6, 25
    HLINE 0, 319, 7, 21

    'Draw bottom silver borders.
    HLINE 0, 319, 176, 21
    HLINE 0, 319, 177, 25

    'Draw outline for energy bar.
    DRAWBOX 21, 181, 125, 193, 23, bFALSE
    DRAWBOX 22, 182, 124, 192, 25, bFALSE

    HLINE 23, 124, 192, 20
    VLINE 124, 183, 192, 20

    'Draw outline for score marker.
    DRAWBOX 238, 181, 297, 193, 23, bFALSE
    DRAWBOX 239, 182, 296, 192, 20, bTRUE

    HLINE 240, 296, 192, 25
    VLINE 296, 183, 192, 25
    HLINE 240, 295, 183, 0

    'Draw Energy bar
    DRAWBOX 21, 181, 125, 193, 23, bFALSE
    DRAWBOX 23, 183, 123, 191, 0, bTRUE
    dE = (Ship(0).Energy / Ship(0).MaxEnergy) * 100
    IF (dE > 0) THEN DRAWBOX 23, 183, 23 + dE, 191, 9, bTRUE

    IF iDebugMode THEN
        DRAWTEXT 23, 7, 15, STR$(INT(dE)) + "%"
    END IF

    'Draw outline for lives.
    DRAWBOX 140, 179, 227, 198, 23, bFALSE
    DRAWBOX 141, 180, 226, 197, 20, bFALSE

    VLINE 158, 180, 197, 20
    VLINE 175, 180, 197, 20
    VLINE 192, 180, 197, 20
    VLINE 209, 180, 197, 20

    HLINE 141, 226, 180, 25
    VLINE 141, 180, 197, 25
END SUB

SUB DRAWLIVES (iLives AS INTEGER)
    SHARED MaskSp() AS LONG, Sprite() AS LONG
    DIM i AS INTEGER

    DRAWBOX 142, 181, 225, 196, 0, bTRUE

    VLINE 158, 180, 197, 20
    VLINE 175, 180, 197, 20
    VLINE 192, 180, 197, 20
    VLINE 209, 180, 197, 20

    FOR i = 0 TO (iLives - 1)
        PUTX 142 + (i * 17), 181, MaskSp(1, 0), Sprite(1, 0)
    NEXT i

END SUB

SUB DRAWSCORE (lScore AS LONG)
    STATIC lPrevScore AS LONG
    STATIC sScoreText AS STRING

    IF (lScore <> lPrevScore) OR (sScoreText = "") THEN
        sScoreText = RIGHT$("       " + LTRIM$(STR$(lScore)), 7)
        lPrevScore = lScore
    END IF

    DRAWBOX 240, 183, 295, 191, 0, bTRUE
    DRAWTEXT 23, 30, 15, sScoreText
END SUB

SUB DRAWSHIPS (iEnemyCount AS INTEGER)
    SHARED Ship() AS ShipType
    SHARED Sprite() AS LONG, MaskSp() AS LONG, Effect() AS LONG
    SHARED iDebugMode AS INTEGER

    DIM iSpriteIndex AS INTEGER
    DIM i AS INTEGER
    DIM dE AS INTEGER
    FOR i = 0 TO iEnemyCount
        iSpriteIndex = IIF(i = 0, 0, Ship(i).ShipType + 1)

        'Debug Ship Energy Level
        IF iDebugMode AND (i <> 0) THEN
            dE = INT(10 * Ship(i).Energy / Ship(i).MaxEnergy)

            IF dE < 0 THEN dE = 0
            IF dE > 10 THEN dE = 10
            HLINE Ship(i).Position.X + 3, Ship(i).Position.X + 13, Ship(i).Position.Y + 16, 4
            HLINE Ship(i).Position.X + 3, Ship(i).Position.X + 3 + dE, Ship(i).Position.Y + 16, IIF%(dE = 10, 2, IIF%(dE > 5, 14, 4))
        END IF

        IF (Ship(i).State = sNORMAL) THEN
            PUTX Ship(i).Position.X, Ship(i).Position.Y, MaskSp(1, iSpriteIndex), Sprite(1, iSpriteIndex)
        ELSEIF (Ship(i).State >= sEXPLO2) THEN
            PUTX Ship(i).Position.X, Ship(i).Position.Y, Effect(1, 9), Effect(1, 4)
        ELSEIF (Ship(i).State >= sEXPLO1) THEN
            PUTX Ship(i).Position.X, Ship(i).Position.Y, Effect(1, 8), Effect(1, 3)
        END IF
    NEXT i
END SUB

SUB DRAWSHOTS (iShotCount AS INTEGER)
    SHARED Shot() AS ShotType
    SHARED Effect() AS LONG

    DIM iShot AS INTEGER

    FOR iShot = 0 TO (iMAXSHOTS - 1)
        IF (Shot(iShot).Fired) THEN
            IF (Shot(iShot).Direction = dUP) THEN
                PUTX Shot(iShot).Position.X, Shot(iShot).Position.Y, Effect(1, 5), Effect(1, 0)
            ELSE
                PUTX Shot(iShot).Position.X, Shot(iShot).Position.Y, Effect(1, 5 + Shot(iShot).ShotType), Effect(1, Shot(iShot).ShotType)
            END IF
        END IF
    NEXT iShot
END SUB

SUB DRAWSTARS (iStarCount AS INTEGER)
    SHARED Star() AS StarType

    DIM i AS INTEGER
    FOR i = 0 TO (iStarCount - 1)
        PLOT Star(i).X, Star(i).Y, Star(i).C
    NEXT i
END SUB

SUB DRAWTEXT (Lin AS INTEGER, Col AS INTEGER, C AS INTEGER, Text AS STRING)
    IF LEN(Text) > 0 THEN
        PRINTTXT Col * 8, Lin * 8, C, VARSEG(Text), SADD(Text), LEN(Text)
    END IF
END SUB

SUB HALLFAME (lScore AS LONG)
    DIM iNum AS INTEGER
    DIM Entry(10) AS EntryType

    OPEN BasePath$ + "HALL.DAT" FOR BINARY AS #1

    IF (LOF(1) <> 0) THEN
        FOR iNum = 0 TO 9
            GET #1, , Entry(iNum)
        NEXT iNum
    ELSE
        Entry(0).PName = "Lucas Kanebley Tavares"
        Entry(0).Score = 40750
        FOR iNum = 1 TO 9
            Entry(iNum).PName = ""
            Entry(iNum).Score = 0
        NEXT iNum
    END IF

    IF (lScore > 0) THEN
        IF (lScore > Entry(9).Score) THEN
            DIM PName AS STRING * 30
            CLS : LOCATE 1, 1
            INPUT "ENTER YOUR NAME: ", PName

            FOR iNum = 8 TO 0 STEP -1
                Entry(iNum + 1) = Entry(iNum)
                IF (lScore < Entry(iNum).Score) THEN
                    EXIT FOR
                END IF
            NEXT iNum
            Entry(iNum + 1).PName = PName
            Entry(iNum + 1).Score = lScore

            SEEK #1, 1
            FOR iNum = 0 TO 9
                PUT #1, , Entry(iNum)
            NEXT iNum
        END IF
    END IF

    CLRSCR 0
    DRAWTEXT 6, 14, 4, "HALL OF FAME"

    FOR iNum = 0 TO 9
        Y% = 8 + iNum
        IF iNum < 9 THEN
            DRAWTEXT Y%, 1, 9, "0" + LTRIM$(STR$(iNum + 1)) + "."
        ELSE
            DRAWTEXT Y%, 1, 9, "10."
        END IF
        DRAWTEXT Y%, 4, 9, Entry(iNum).PName
        DRAWTEXT Y%, 32, 9, STR$(Entry(iNum).Score)
    NEXT iNum
    DUMP
    SLEEP

    CLOSE #1
END SUB

FUNCTION IIF% (Condition AS INTEGER, TrueVal AS INTEGER, FalseVal AS INTEGER)
    IF Condition THEN IIF = TrueVal ELSE IIF = FalseVal
END FUNCTION

'This routine sets up enemy ships classes.
SUB INITENEMYCLASSES

    '"Imports" locally declared array in main module, this way it doesn't have to
    'be passed as an argument.
    SHARED EnemyClass() AS EnemyShipClassType

    'Defines ship's boundaries.
    EnemyClass(0).Boundaries.Top = 0
    EnemyClass(0).Boundaries.Left = 2
    EnemyClass(0).Boundaries.Bottom = 9
    EnemyClass(0).Boundaries.Right = 13

    'Defines ship's energy settings.
    EnemyClass(0).Cost.Movement = 2
    EnemyClass(0).Cost.Shot = 60
    EnemyClass(0).EnergyRestoreSpeed = 20
    EnemyClass(0).MaxEnergy = 260

    'Defines ship's control variables.
    EnemyClass(0).Acceleration = 2
    EnemyClass(0).MaxSpeed = 2
    EnemyClass(0).Friction = 1
    EnemyClass(0).Intelligence = 0

    'Defines ship's shot boundaries.
    EnemyClass(0).ShotBounds.Top = 7
    EnemyClass(0).ShotBounds.Left = 2
    EnemyClass(0).ShotBounds.Bottom = 10
    EnemyClass(0).ShotBounds.Right = 13

    'Defines ship's shot information.
    EnemyClass(0).ShotType = 1
    EnemyClass(0).ShotSpeed = 2
    EnemyClass(0).ShotCooldown = 25

    'Defines ship's boundaries.
    EnemyClass(1).Boundaries.Top = 1
    EnemyClass(1).Boundaries.Left = 2
    EnemyClass(1).Boundaries.Bottom = 11
    EnemyClass(1).Boundaries.Right = 13

    'Defines ship's energy settings.
    EnemyClass(1).Cost.Movement = 1
    EnemyClass(1).Cost.Shot = 120
    EnemyClass(1).EnergyRestoreSpeed = 10
    EnemyClass(1).MaxEnergy = 260

    'Defines ship's control variables.
    EnemyClass(1).Acceleration = 3
    EnemyClass(1).MaxSpeed = 3
    EnemyClass(1).Friction = 1
    EnemyClass(1).Intelligence = 1

    'Defines ship's shot boundaries.
    EnemyClass(1).ShotBounds.Top = 10
    EnemyClass(1).ShotBounds.Left = 4
    EnemyClass(1).ShotBounds.Bottom = 11
    EnemyClass(1).ShotBounds.Right = 11

    'Defines ship's shot information.
    EnemyClass(1).ShotType = 2
    EnemyClass(1).ShotSpeed = 4
    EnemyClass(1).ShotCooldown = 80

END SUB

'This routines initializes all game data.
SUB INITGAME

    '"Imports" locally declared arrays in main module, this way they don't have to
    'be passed as arguments.
    SHARED Cost()       AS EnergyCostsType
    SHARED EnemyClass() AS EnemyShipClassType
    SHARED Ship()       AS ShipType
    SHARED Shot()       AS ShotType
    SHARED Star()       AS StarType

    '"Imports" locally declared variables in main module, this way they don't
    'have to be passed as arguments.
    SHARED iEnemyCount AS INTEGER
    SHARED iStarCount  AS INTEGER
    SHARED iShotCount  AS INTEGER

    Cost(0).Movement = 15
    Cost(0).Shot = 50

    Cost(1) = EnemyClass(0).Cost
    Cost(2) = EnemyClass(1).Cost

    'Declares multiple purpose indexing variable for loops.
    DIM iNum AS INTEGER

    'Defines ship's boundaries.
    Ship(0).Boundaries.Top = 0
    Ship(0).Boundaries.Left = 1
    Ship(0).Boundaries.Bottom = 14
    Ship(0).Boundaries.Right = 14

    'Defines ship's energy settings.
    Ship(0).Energy = 320
    Ship(0).MaxEnergy = 320
    Ship(0).EnergyRestoreSpeed = 30

    'Defines ship's control variables.
    Ship(0).Acceleration = 3
    Ship(0).Speed = 0
    Ship(0).MaxSpeed = 4
    Ship(0).Friction = 1
    Ship(0).State = sNORMAL

    'Initializes ship's position.
    Ship(0).Position.X = INT((303 - 0 + 1) * RND + 0)
    Ship(0).Position.Y = 159

    'Defines own type (not used except for enemy ships).
    Ship(0).ShipType = 0

    'Defines ship's shot boundaries.
    Ship(0).ShotBounds.Top = 5
    Ship(0).ShotBounds.Left = 2
    Ship(0).ShotBounds.Bottom = 8
    Ship(0).ShotBounds.Right = 13

    'Defines ship's shot information.
    Ship(0).ShotType = 0
    Ship(0).ShotSpeed = 2
    Ship(0).ShotCooldown = 10
    Ship(0).CooldownTimer = 0

    'Initializes enemy count.
    iEnemyCount = INT((iMAXENEMY - 1 + 1) * RND + 1)

    'Loops through all enemies setting them up.
    FOR iNum = 1 TO iEnemyCount
        Ship(iNum).ShipType = INT((1 - 0 + 1) * RND + 0)

        Ship(iNum).Boundaries = EnemyClass(Ship(iNum).ShipType).Boundaries

        Ship(iNum).Energy = EnemyClass(Ship(iNum).ShipType).MaxEnergy
        Ship(iNum).MaxEnergy = EnemyClass(Ship(iNum).ShipType).MaxEnergy
        Ship(iNum).EnergyRestoreSpeed = EnemyClass(Ship(iNum).ShipType).EnergyRestoreSpeed

        Ship(iNum).Position.X = INT((303 - 0 + 1) * RND + 0)
        Ship(iNum).Position.Y = 8

        Ship(iNum).Acceleration = EnemyClass(Ship(iNum).ShipType).Acceleration
        Ship(iNum).MaxSpeed = EnemyClass(Ship(iNum).ShipType).MaxSpeed
        Ship(iNum).Friction = EnemyClass(Ship(iNum).ShipType).Friction
        Ship(iNum).Speed = 0
        Ship(iNum).State = sNORMAL
        Ship(iNum).WanderDir = 0
        Ship(iNum).WanderTimer = 0

        Ship(iNum).ShotBounds = EnemyClass(Ship(iNum).ShipType).ShotBounds
        Ship(iNum).ShotType = EnemyClass(Ship(iNum).ShipType).ShotType
        Ship(iNum).ShotSpeed = EnemyClass(Ship(iNum).ShipType).ShotSpeed
        Ship(iNum).ShotCooldown = EnemyClass(Ship(iNum).ShipType).ShotCooldown
        Ship(iNum).CooldownTimer = 0
    NEXT iNum

    FOR iNum = iEnemyCount + 1 TO iMAXENEMY
        Ship(iNum).State = sUNEXST
    NEXT iNum

    DIM iStarTotal AS INTEGER
    iStarTotal = INT(((iMAXSTARS - 1) - iMINSTARS + 1) * RND + iMINSTARS)
    iStarCount = 0
    FOR iNum = 0 TO iStarTotal - 1
        STARCREATE INT((31 - 16 + 1) * RND + 16), bTRUE
    NEXT iNum

    iShotCount = 0
    FOR iNum = 0 TO (iMAXSHOTS - 1)
        Shot(iNum).Fired = bFALSE
    NEXT iNum

END SUB

'This routine loads palettes and sprites, setting up all necessary graphics
'for the game.
SUB INITGRAPHICS

    '"Imports" locally declared arrays in main module, this way they don't have to
    'be passed as arguments.
    SHARED Pal()    AS LONG
    SHARED Effect() AS LONG
    SHARED MaskSp() AS LONG
    SHARED Sprite() AS LONG

    'Opens palette file.
    OPEN BasePath$ + "GCRUISE.PAL" FOR BINARY AS #1

    'If file is empty, leave program.
    IF (LOF(1) = 0) THEN
        UNINSTALLKEYB
        SCREEN 0
        WIDTH 80, 25
        PRINT "Palette file not found"
        SYSTEM
    END IF

    'Loads palette.
    FOR iN = 0 TO 255
        GET #1, , Pal(iN)
    NEXT iN

    'Closes file.
    CLOSE #1

    'Set palette.
    PALETTE USING Pal

    'Loads effects.
    DEF SEG = VARSEG(Effect(0, 0))
    BLOAD BasePath$ + "GCRUISE.EFX", VARPTR(Effect(0, 0))

    'Loads masks.
    DEF SEG = VARSEG(MaskSp(0, 0))
    BLOAD BasePath$ + "GCRUISE.MSK", VARPTR(MaskSp(0, 0))

    'Loads sprites.
    DEF SEG = VARSEG(Sprite(0, 0))
    BLOAD BasePath$ + "GCRUISE.SPR", VARPTR(Sprite(0, 0))

    'Resets working segment.
    DEF SEG
END SUB

'This is the main menu routine, it returns the index of the selected option.
FUNCTION MAINMENU%

    'Declares and initializes iOption variable.
    DIM iOption AS INTEGER
    iOption = 0

    'Declares sKey variable.
    DIM sKey AS STRING

    'Draws menu background and labels.
    GOSUB DrawScreen
    DO
        GOSUB DrawLabels
        DUMP

        'Clears keyboard buffer.
        DEF SEG = &H40
        POKE &H1A, PEEK(&H1C)
        DEF SEG

        'Reads keyboard input.
        sKey = ""
        DO
            sKey = INKEY$
        LOOP UNTIL (sKey <> "")

        SELECT CASE sKey
            'If up arrow key pressed, move one option up.
        CASE CHR$(0) + CHR$(72)
            iOption = iOption - 1
            IF (iOption = -1) THEN iOption = 2

            'If down arrow key pressed, move one option down.
        CASE CHR$(0) + CHR$(80)
            iOption = iOption + 1
            IF (iOption = 3) THEN iOption = 0

            'In enter pressed return current option.
        CASE CHR$(13)
            MAINMENU = iOption
            EXIT FUNCTION

            'if escape pressed move option to exit game.
        CASE CHR$(27)
            iOption = 2
        END SELECT
    LOOP
    EXIT FUNCTION

    'Draws menu background.
    DrawScreen:
    CLRSCR 0
    DRAWTEXT 1, 11, 4, "GALACTIC CRUISE X"
    DEF SEG = VPAGESEG
    BLOAD BasePath$ + "GCRUISE.TTL", VPAGEOFF + (2 * 8 * 320&)
    DEF SEG
    RETURN

    'Draws menu labels.
    DrawLabels:
    DRAWTEXT 18, 14, 4, "MAIN MENU"
    DRAWTEXT 20, 14, IIF(iOption = 0, 9, 1), "GAME START"
    DRAWTEXT 21, 13, IIF(iOption = 1, 9, 1), "HALL OF FAME"
    DRAWTEXT 22, 17, IIF(iOption = 2, 12, 1), "EXIT"
    RETURN

END FUNCTION

'This routine moves ships around, it receives the ship to move, the direction
'in which it should move the ship and which ship type costs should be charged.
SUB MOVE (iShip AS INTEGER, dDir AS INTEGER, iCost AS INTEGER)

    '"Imports" locally declared arrays on main module.
    SHARED Cost() AS EnergyCostsType
    SHARED Ship() AS ShipType

    'Updates ship energy and speed.
    Ship(iShip).Energy = Ship(iShip).Energy - Cost(iCost).Movement
    Ship(iShip).Speed = Ship(iShip).Speed + (dDir * Ship(iShip).Acceleration)

    IF Ship(iShip).Speed > Ship(iShip).MaxSpeed THEN
        Ship(iShip).Speed = Ship(iShip).MaxSpeed
    END IF

    IF Ship(iShip).Speed < -Ship(iShip).MaxSpeed THEN
        Ship(iShip).Speed = -Ship(iShip).MaxSpeed
    END IF

END SUB

SUB RANDOMEVENT
    SHARED iStarCount AS INTEGER

    DIM iEvent AS INTEGER
    iEvent = INT(1000 * RND)
    SELECT CASE iEvent
    CASE 0 TO 699
        STARCREATE 16 * RND + 16, bFALSE

    CASE 700 TO 769
        iStarCount = iStarCount - 1

    CASE 770 TO 799
        STARCREATE 16 * RND + 1, bFALSE

    CASE 800 TO 999
        ' DO NOTHING

    CASE ELSE
        SHIPCREATE
    END SELECT
END SUB

'This is the game sub, here's where everything happens, updating the screen,
'the energy, the ships, the shots and the stars.
FUNCTION RUNGAME&

    SHARED iEnemyCount  AS INTEGER
    SHARED iShotCount   AS INTEGER
    SHARED iStarCount   AS INTEGER
    SHARED iLives       AS INTEGER
    SHARED iDebugMode     AS INTEGER

    DIM lScore          AS LONG

    DIM sRenderInterval AS SINGLE
    DIM sRenderAccum    AS SINGLE
    DIM bRender         AS INTEGER

    DIM lNow            AS LONG
    DIM lStart          AS LONG
    DIM lDelta          AS LONG
    DIM lRenderedFrames AS LONG
    DIM lUpdateCount    AS LONG
    DIM sUPS            AS SINGLE
    DIM sFPS            AS SINGLE
    DIM sStatText       AS STRING


    lScore = 0
    iLives = 5

    sRenderInterval = TICKHZ / TARGETFPS
    sRenderAccum = 0

    lUpdateCount = 0
    lRenderedFrames = 0
    lStart = GETTICKS&
    sStatText = ""

    DO
        IF (lScore <> 0) THEN
            lScore = lScore + 100
        END IF

        INITGAME
        DO
            KEYCLEARBUF

            UPDATESHIPS iEnemyCount, iLives
            UPDATESHOTS iShotCount, iEnemyCount, lScore
            UPDATESTARS iStarCount
            RANDOMEVENT
            UPDATESCORE lScore, iLives

            IF (KEYDOWN(kDEBUG)) THEN iDebugMode = bTRUE
            IF (KEYDOWN(kESC)) THEN iLives = 0

            lUpdateCount = lUpdateCount + 1
            sRenderAccum = sRenderAccum + 1
            bRender = 0

            IF sRenderAccum >= sRenderInterval THEN
                CLRSCR 0

                DRAWHUD
                DRAWLIVES iLives
                DRAWSCORE lScore
                DRAWSHIPS iEnemyCount
                DRAWSHOTS iShotCount
                DRAWSTARS iStarCount

                lRenderedFrames = lRenderedFrames + 1

                lNow = GETTICKS&
                lDelta = lNow - lStart
                IF iDebugMode AND lDelta >= TICKHZ THEN
                    sUPS = (lUpdateCount * TICKHZ) / lDelta
                    sFPS = (lRenderedFrames * TICKHZ) / lDelta
                    sStatText = "UPS: " + STR$(INT(sUPS)) + " FPS: " + STR$(INT(sFPS))
                    sStatText = sStatText + " SHOTS: " + STR$(iShotCount) + " ENEMIES: " + STR$(iEnemyCount)
                    lUpdateCount = 0
                    lRenderedFrames = 0
                    lStart = lNow
                END IF
                DRAWTEXT 0, 0, 15, sStatText

                bRender = 1
                sRenderAccum = sRenderAccum - sRenderInterval
            END IF

            'WAITVSYNC
            WAITTICKS 1

            IF bRender THEN DUMP
        LOOP UNTIL (KEYDOWN(kESC) OR iEnemyCount = 0 OR iLives = 0)
    LOOP WHILE (iLives > 0)
    RUNGAME& = lScore
    EXIT FUNCTION

END FUNCTION

SUB SHIPCREATE
    SHARED iEnemyCount  AS INTEGER
    SHARED Ship()       AS ShipType
    SHARED EnemyClass() AS EnemyShipClassType

    DIM iShip AS INTEGER

    IF (iEnemyCount < iMAXENEMY) THEN
        FOR iShip = 1 TO iMAXENEMY - 1
            IF (Ship(iShip).State = sUNEXST) THEN EXIT FOR
        NEXT iShip

        Ship(iShip).ShipType = INT((1 - 0 + 1) * RND + 0)
        Ship(iShip).Boundaries = EnemyClass(Ship(iShip).ShipType).Boundaries

        Ship(iShip).Energy = EnemyClass(Ship(iShip).ShipType).MaxEnergy
        Ship(iShip).MaxEnergy = EnemyClass(Ship(iShip).ShipType).MaxEnergy
        Ship(iShip).EnergyRestoreSpeed = EnemyClass(Ship(iShip).ShipType).EnergyRestoreSpeed

        Ship(iShip).Position.X = INT((303 - 0 + 1) * RND + 0)
        Ship(iShip).Position.Y = 8

        Ship(iShip).Acceleration = EnemyClass(Ship(iShip).ShipType).Acceleration
        Ship(iShip).Speed = 0
        Ship(iShip).MaxSpeed = EnemyClass(Ship(iShip).ShipType).MaxSpeed
        Ship(iShip).Friction = EnemyClass(Ship(iShip).ShipType).Friction
        Ship(iShip).State = sNORMAL
        Ship(iShip).WanderDir = 0
        Ship(iShip).WanderTimer = 0

        Ship(iShip).ShotBounds = EnemyClass(Ship(iShip).ShipType).ShotBounds
        Ship(iShip).ShotType = EnemyClass(Ship(iShip).ShipType).ShotType
        Ship(iShip).ShotSpeed = EnemyClass(Ship(iShip).ShipType).ShotSpeed
        Ship(iShip).ShotCooldown = EnemyClass(Ship(iShip).ShipType).ShotCooldown
        Ship(iShip).CooldownTimer = 0

        IF iShip > iEnemyCount THEN
            iEnemyCount = iShip
        END IF
    END IF
END SUB

'This routine fires shots, it's used for simplifying code reading on the
'UPDATESHIP and RUNGAME subs.
SUB SHOOT (iShip AS INTEGER, iCost AS INTEGER)

    '"Imports" local variable holding shot count from main module.
    SHARED iShotCount AS INTEGER

    '"Imports" useful arrays from main module.
    SHARED Cost() AS EnergyCostsType
    SHARED Ship() AS ShipType
    SHARED Shot() AS ShotType

    'finds first free shot on list.
    FOR iShot = 0 TO (iMAXSHOTS - 1)
        IF (NOT Shot(iShot).Fired) THEN EXIT FOR
    NEXT iShot

    'updates ship's energy and generates new shot info.
    Ship(iShip).Energy = Ship(iShip).Energy - Cost(iCost).Shot
    Shot(iShot).Fired = bTRUE
    Shot(iShot).Position = Ship(iShip).Position
    IF (iShip = 0) THEN
        Shot(iShot).Direction = dUP
    ELSE
        Shot(iShot).Direction = dDOWN
    END IF
    Shot(iShot).Boundaries = Ship(iShip).ShotBounds
    Shot(iShot).ShotType = Ship(iShip).ShotType
    Shot(iShot).Speed = Ship(iShip).ShotSpeed

    Ship(iShip).CooldownTimer = Ship(iShip).ShotCooldown

    'Increases shot count.
    iShotCount = iShotCount + 1

END SUB

SUB STARCREATE (C AS INTEGER, bYSpread AS INTEGER)
    SHARED iStarCount AS INTEGER
    SHARED Star() AS StarType

    IF (iStarCount < (iMAXSTARS - 1)) THEN
        Star(iStarCount).X = INT(320 * RND)
        Star(iStarCount).Y = IIF(bYSpread = bTRUE, INT(180 * RND) + 8, 8)
        Star(iStarCount).S = INT(5 * RND) + 1
        Star(iStarCount).C = C

        iStarCount = iStarCount + 1
    END IF
END SUB

SUB UPDATESCORE (lScore AS LONG, iLives AS INTEGER)
    STATIC iLastScore AS INTEGER

    IF ((lScore \ 10000) > iLastScore) THEN
        iLastScore = lScore \ 10000
        IF (iLives < 5) THEN
            iLives = iLives + 1
        END IF
    END IF
END SUB

'This is basically the enemy ship's AI, it's pretty... roustic, as I wanted to
'implements neural nets on this it's kinda disappointing but I'm really low
'on time latelly to work on projects such as this.
SUB UPDATESHIP (ShipIndex AS INTEGER)

    '"Imports" locally declared arrays on main module.
    SHARED Cost()       AS EnergyCostsType
    SHARED EnemyClass() AS EnemyShipClassType
    SHARED Ship()       AS ShipType
    SHARED Shot()       AS ShotType

    '"Imports" locally declared important variables from main module.
    SHARED iEnemyCount AS INTEGER
    SHARED iShotCount  AS INTEGER

    IF Ship(ShipIndex).CooldownTimer > 0 THEN
        Ship(ShipIndex).CooldownTimer = Ship(ShipIndex).CooldownTimer - 1
    END IF

    'Restoration of ship energy.
    IF (Ship(ShipIndex).Speed = 0) THEN
        Ship(ShipIndex).Energy = Ship(ShipIndex).Energy + 5 * (Ship(ShipIndex).EnergyRestoreSpeed / 10)
    ELSE
        Ship(ShipIndex).Energy = Ship(ShipIndex).Energy + (Ship(ShipIndex).EnergyRestoreSpeed / 10)
    END IF
    IF (Ship(ShipIndex).Energy > Ship(ShipIndex).MaxEnergy) THEN Ship(ShipIndex).Energy = Ship(ShipIndex).MaxEnergy

    'Initialization of movement indicators.
    DIM bHit  AS INTEGER
    DIM lMove AS LONG
    bHit = bFALSE
    lMove = 0

    'Shot temporary variable.
    DIM iShot AS INTEGER

    'Calculate player shots position and best direction to move
    FOR iShot = 0 TO (iMAXSHOTS - 1)
        IF (Shot(iShot).Fired) THEN
            IF (Shot(iShot).Direction = dUP) THEN
                IF (Shot(iShot).Position.Y < 158) THEN
                    DIM iTmpY AS INTEGER
                    iTmpY = Shot(iShot).Position.Y
                    Shot(iShot).Position.Y = 0

                    'Verify future collisions between ship being updated and
                    'shots on screen. Shots have weigths according to their
                    'distance to the ship.
                    IF (COLLISION(Shot(iShot), Ship(ShipIndex))) THEN
                        'Flag indicating ship has to move.
                        bHit = bTRUE
                        lMove = lMove + ((Ship(ShipIndex).Position.X - Shot(iShot).Position.X) * (150 - iTmpY))
                    END IF
                    'Restore shot position.
                    Shot(iShot).Position.Y = iTmpY
                END IF
            END IF
        END IF
    NEXT iShot

    'Move of the "dumb"(intelligence 0) enemy.
    IF (EnemyClass(Ship(ShipIndex).ShipType).Intelligence = 0) THEN
        'Offensive action of the ship.
        DIM iFireRange  AS INTEGER
        iFireRange = 120

        DIM iFireChance AS INTEGER
        IF (ABS(Ship(ShipIndex).Position.X - Ship(0).Position.X) < iFireRange) THEN
            IF (CANFIRE%(ShipIndex)) THEN
                iFireChance = 100
                IF (INT(100 * RND) < iFireChance) THEN
                    SHOOT ShipIndex, (Ship(ShipIndex).ShipType + 1)
                END IF
            END IF
        END IF

        'Defensive action of the ship.
        IF (Ship(ShipIndex).WanderTimer > 0) THEN
            Ship(ShipIndex).WanderTimer = Ship(ShipIndex).WanderTimer - 1
        ELSE
            DIM iR AS INTEGER
            iR = INT(100 * RND)

            IF iR < 15 THEN
                Ship(ShipIndex).WanderDir = 0
            ELSEIF iR < 45 THEN
                Ship(ShipIndex).WanderDir = 1
            ELSEIF iR < 75 THEN
                Ship(ShipIndex).WanderDir = -1
            ELSE
                Ship(ShipIndex).WanderDir = 2
            END IF
            Ship(ShipIndex).WanderTimer = 45 + INT(75 * RND)
        END IF

        DIM iMoveReserve AS INTEGER
        iMoveReserve = Cost(Ship(ShipIndex).ShipType + 1).Movement + Cost(Ship(ShipIndex).ShipType + 1).Shot
        IF (Ship(ShipIndex).Energy > iMoveReserve) THEN
            IF (bHit) THEN
                Ship(ShipIndex).WanderDir = SGN(lMove)
                Ship(ShipIndex).WanderTimer = 0
            ELSE
                IF (Ship(ShipIndex).Position.X < 8) THEN
                    Ship(ShipIndex).WanderDir = 1
                    Ship(ShipIndex).WanderTimer = 30 + INT(60 * RND)
                ELSEIF (Ship(ShipIndex).Position.X > 311) THEN
                    Ship(ShipIndex).WanderDir = -1
                    Ship(ShipIndex).WanderTimer = 30 + INT(60 * RND)
                END IF
            END IF

            SELECT CASE Ship(ShipIndex).WanderDir
            CASE -1
                MOVE ShipIndex, dLEFT, (Ship(ShipIndex).ShipType + 1)
            CASE 1
                MOVE ShipIndex, dRIGHT, (Ship(ShipIndex).ShipType + 1)
            CASE 2
                IF Ship(ShipIndex).Position.X < Ship(0).Position.X THEN
                    MOVE ShipIndex, dRIGHT, (Ship(ShipIndex).ShipType + 1)
                ELSE
                    MOVE ShipIndex, dLEFT, (Ship(ShipIndex).ShipType + 1)
                END IF
            CASE ELSE
                'Do nothing.
            END SELECT
        END IF

        'Move of the "smart"(intelligence 1) enemy.
    ELSEIF (EnemyClass(Ship(ShipIndex).ShipType).Intelligence = 1) THEN
        'Defensive action of the ship.
        IF (Ship(ShipIndex).Energy > Cost(Ship(ShipIndex).ShipType + 1).Movement) THEN
            IF (bHit) THEN
                MOVE ShipIndex, SGN(lMove), (Ship(ShipIndex).ShipType + 1)
            ELSE
                IF (Ship(ShipIndex).Position.X < 8) THEN
                    MOVE ShipIndex, dRIGHT, (Ship(ShipIndex).ShipType + 1)
                ELSEIF (Ship(ShipIndex).Position.X > 311) THEN
                    MOVE ShipIndex, dLEFT, (Ship(ShipIndex).ShipType + 1)
                ELSE
                    IF (Ship(ShipIndex).Energy >= 3 * Cost(Ship(ShipIndex).ShipType + 1).Movement + 2 * Cost(Ship(ShipIndex).ShipType + 1).Shot) THEN
                        IF (Ship(ShipIndex).Position.X < Ship(0).Position.X) THEN
                            MOVE ShipIndex, dRIGHT, (Ship(ShipIndex).ShipType + 1)
                        ELSE
                            MOVE ShipIndex, dLEFT, (Ship(ShipIndex).ShipType + 1)
                        END IF
                    END IF
                END IF
            END IF
        END IF
        'Offensive action of the ship.
        IF (ABS(Ship(ShipIndex).Position.X - Ship(0).Position.X) < 18) THEN
            IF (CANFIRE%(ShipIndex)) THEN
                SHOOT ShipIndex, (Ship(ShipIndex).ShipType + 1)
            END IF
        END IF

    END IF

    Ship(ShipIndex).Position.X = Ship(ShipIndex).Position.X + Ship(ShipIndex).Speed
    IF (Ship(ShipIndex).Position.X < 0) THEN Ship(ShipIndex).Position.X = 0
    IF (Ship(ShipIndex).Position.X > 303) THEN Ship(ShipIndex).Position.X = 303

    APPLYFRICTION ShipIndex

    EXIT SUB

END SUB

SUB UPDATESHIPS (iEnemyCount AS INTEGER, iLives AS INTEGER)
    SHARED Cost() AS EnergyCostsType
    SHARED Ship() AS ShipType
    DIM iShip AS INTEGER

    IF (Ship(0).State = sNORMAL) THEN
        'Start by player's ship.
        'If player presses the left key then accelerate ship left.
        IF ((KEYDOWN(kLEFT)) AND (Ship(0).Energy > Cost(0).Movement)) THEN
            Ship(0).Speed = Ship(0).Speed + (dLEFT * Ship(0).Acceleration)
            Ship(0).Energy = Ship(0).Energy - Cost(0).Movement
        END IF

        'If player presses the right key then accelerate ship right.
        IF ((KEYDOWN(kRIGHT)) AND (Ship(0).Energy > Cost(0).Movement)) THEN
            Ship(0).Speed = Ship(0).Speed + (dRIGHT * Ship(0).Acceleration)
            Ship(0).Energy = Ship(0).Energy - Cost(0).Movement
        END IF

        'Adjust to new position checking for collision on borders.
        Ship(0).Position.X = Ship(0).Position.X + Ship(0).Speed
        IF (Ship(0).Position.X < 0) THEN
            Ship(0).Position.X = 0
            Ship(0).Speed = 0
        END IF
        IF (Ship(0).Position.X > 304) THEN
            Ship(0).Position.X = 304
            Ship(0).Speed = 0
        END IF

        APPLYFRICTION 0

        IF (Ship(0).Speed = 0) THEN
            Ship(0).Energy = Ship(0).Energy + 2 * (Ship(0).EnergyRestoreSpeed / 10)
        ELSE
            Ship(0).Energy = Ship(0).Energy + (Ship(0).EnergyRestoreSpeed / 10)
        END IF
        IF (Ship(0).Energy > Ship(0).MaxEnergy) THEN Ship(0).Energy = Ship(0).MaxEnergy

        IF (KEYDOWN(kSPACE)) THEN
            IF (Ship(0).CooldownTimer = 0) AND (iShotCount < iMAXSHOTS) AND (Ship(0).Energy > Cost(0).Shot) THEN
                SHOOT 0, 0
            END IF
        END IF

        IF Ship(0).CooldownTimer > 0 THEN
            Ship(0).CooldownTimer = Ship(0).CooldownTimer - 1
        END IF
        'If ship exploded, take life and restart
    ELSEIF (Ship(0).State = sUNEXST) THEN
        iLives = iLives - 1

        Ship(0).State = sNORMAL
        Ship(0).Energy = 320
        Ship(0).MaxEnergy = 320
        Ship(0).Speed = 0
        Ship(0).Position.X = INT((303 - 0 + 1) * RND + 0)
        Ship(0).Position.Y = 159
        Ship(0).CooldownTimer = 0

        'If ship's exploding then draw it exploding.
    ELSEIF (Ship(0).State >= sEXPLO2) THEN
        Ship(0).State = Ship(0).State + 1
        'If ship's exploding then draw it exploding.
    ELSEIF (Ship(0).State >= sEXPLO1) THEN
        Ship(0).State = Ship(0).State + 1
    END IF

    'I'm not very proud of the following, it's rather "unclean", or let's
    'just say it was a quick and dirty fix to the explosion time problem.
    'Whereas I wouldn't know how long an explosing was supposed to last, so
    'I just mended it via a variable that cycles in intervals:
    ' * 0    - sNORMAL: Ship exists and is active.
    ' * 1, 2 - sEXPLO1: Ship is starting to explode.
    ' * 3, 4 - sEXPLO2: Ship is ending it's explosion.
    ' * 5    - sUNEXST: Ship unexistant (exploded or never initialized).
    'Again, I am aware that this is a somewhat dirty fix to the problem, but
    'doing concurrent programming in QB can really be a pain in the ass.
    FOR i = 1 TO iEnemyCount
        'Check ship state and draw it accordingly
        IF (Ship(i).State = sNORMAL) THEN
            UPDATESHIP i
            'If ship is unexistant, move another ship to it's place.
        ELSEIF (Ship(i).State = sUNEXST) THEN
            iEnemyCount = iEnemyCount - 1

            'Defines ship's boundaries.
            Ship(i).Boundaries = Ship(iEnemyCount + 1).Boundaries

            'Defines ship's energy settings.
            Ship(i).Energy = Ship(iEnemyCount + 1).Energy
            Ship(i).MaxEnergy = Ship(iEnemyCount + 1).MaxEnergy
            Ship(i).EnergyRestoreSpeed = Ship(iEnemyCount + 1).EnergyRestoreSpeed

            'Defines ship's control variables.
            Ship(i).Acceleration = Ship(iEnemyCount + 1).Acceleration
            Ship(i).Speed = Ship(iEnemyCount + 1).Speed
            Ship(i).MaxSpeed = Ship(iEnemyCount + 1).MaxSpeed
            Ship(i).Friction = Ship(iEnemyCount + 1).Friction
            Ship(i).State = Ship(iEnemyCount + 1).State
            Ship(i).WanderDir = Ship(iEnemyCount + 1).WanderDir
            Ship(i).WanderTimer = Ship(iEnemyCount + 1).WanderTimer

            'Initializes ship's position.
            Ship(i).Position = Ship(iEnemyCount + 1).Position

            'Defines own type (not used except for enemy ships).
            Ship(i).ShipType = Ship(iEnemyCount + 1).ShipType

            'Defines ship's shot boundaries.
            Ship(i).ShotBounds = Ship(iEnemyCount + 1).ShotBounds

            'Defines ship's shot information.
            Ship(i).ShotType = Ship(iEnemyCount + 1).ShotType
            Ship(i).ShotSpeed = Ship(iEnemyCount + 1).ShotSpeed
            Ship(i).ShotCooldown = Ship(iEnemyCount + 1).ShotCooldown
            Ship(i).CooldownTimer = Ship(iEnemyCount + 1).CooldownTimer

            'If ship's exploding then draw it exploding.
        ELSEIF (Ship(i).State >= sEXPLO2) THEN
            Ship(i).State = Ship(i).State + 1
            'If ship's exploding then draw it exploding.
        ELSEIF (Ship(i).State >= sEXPLO1) THEN
            Ship(i).State = Ship(i).State + 1
        END IF
    NEXT i

END SUB

SUB UPDATESHOTS (iShotCount AS INTEGER, iEnemyCount AS INTEGER, lScore AS LONG)
    SHARED Ship() AS ShipType
    SHARED Shot() AS ShotType

    DIM iShip AS INTEGER
    DIM iShot AS INTEGER

    FOR iShot = 0 TO (iMAXSHOTS - 1)
        IF (Shot(iShot).Fired) THEN
            IF (Shot(iShot).Direction = dUP) THEN
                Shot(iShot).Position.Y = Shot(iShot).Position.Y - Shot(iShot).Speed
                IF (Shot(iShot).Position.Y < 0) THEN
                    Shot(iShot).Fired = bFALSE
                    iShotCount = iShotCount - 1
                ELSE
                    IF (Shot(iShot).Position.Y < 16) THEN
                        FOR iShip = 1 TO iEnemyCount
                            IF (Ship(iShip).State = sNORMAL) THEN
                                IF (COLLISION(Shot(iShot), Ship(iShip))) THEN
                                    Shot(iShot).Fired = bFALSE
                                    iShotCount = iShotCount - 1
                                    Ship(iShip).State = sEXPLO1
                                    IF (Ship(iShip).ShipType = 0) THEN
                                        lScore = lScore + 150
                                    ELSE
                                        lScore = lScore + 250
                                    END IF
                                END IF
                            END IF
                        NEXT iShip
                    END IF

                END IF
            ELSE
                Shot(iShot).Position.Y = Shot(iShot).Position.Y + Shot(iShot).Speed
                IF (Shot(iShot).Position.Y > 159) THEN
                    Shot(iShot).Fired = bFALSE
                    iShotCount = iShotCount - 1
                ELSE
                    IF (Shot(iShot).Position.Y > 143) THEN
                        IF (Ship(0).State = sNORMAL) THEN
                            IF (COLLISION(Shot(iShot), Ship(0))) THEN
                                Shot(iShot).Fired = bFALSE
                                iShotCount = iShotCount - 1
                                Ship(0).State = sEXPLO1
                                lScore = lScore - 200
                                IF (lScore < 0) THEN lScore = 0
                            END IF
                        END IF
                    END IF
                END IF

            END IF
        END IF
    NEXT iShot
END SUB

SUB UPDATESTARS (iStarCount AS INTEGER)
    SHARED Star() AS StarType

    DIM iStar AS INTEGER
    iStar = 0
    WHILE (iStar < iStarCount)
        IF ((Star(iStar).Y + Star(iStar).S) > 175) THEN
            Star(iStar) = Star(iStarCount - 1)
            iStarCount = iStarCount - 1
        ELSE
            Star(iStar).Y = Star(iStar).Y + Star(iStar).S
            iStar = iStar + 1
        END IF
    WEND

END SUB

