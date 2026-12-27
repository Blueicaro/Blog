unit Battleship.Core;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils;

const
  GRID_SIZE = 10;

type
  TGrid = array[0..GRID_SIZE - 1, 0..GRID_SIZE - 1] of char;
  TShipGrid = array[0..GRID_SIZE - 1, 0..GRID_SIZE - 1] of integer;

  //Contiene un barco y la información sobre él
  TShip = record
    Name: string;
    Length: integer;
    Hits: integer;
    Sunk: boolean;
    Placed: boolean;
    StartRow, StartCol: integer;
    Horizontal: boolean;
  end;

  //Estado del juego
  TGameState = record
    OwnBoard: TGrid;
    TargetBoard: TGrid;
    ShipAt: TShipGrid;
    Ships: array of TShip;
    NoContactRule: boolean;
  end;

//Iniciar el juego
procedure InitGame(var State: TGameState; NoContactRule: boolean = True);

//Indica si se puede colocar un barco
function CanPlaceShip(const State: TGameState; ShipIdx, StartRow, StartCol: integer;
  Horizontal: boolean; out Reason: string): boolean;

//Coloca el barco
function PlaceShip(var State: TGameState; ShipIdx, StartRow, StartCol: integer;
  Horizontal: boolean; out Reason: string): boolean;

//Mostar tablero
procedure PrintBoards(const State: TGameState);

//Comprueba coordenadas
function TryParseCoord(const Input: string; out Row, Col: integer): boolean;

//Fase de colocación de barcos
procedure PlacementPhase(var State: TGameState);

//Indica si todos los barcos están colocados
function AllShipsPlaced(const State: TGameState): boolean;

//Colocación de los barcos automática
procedure AutoPlaceFleet(var State: TGameState; MaxAttemptsPerShip: Integer = 2000);


implementation

procedure InitGame(var State: TGameState; NoContactRule: boolean);
var
  R, C: integer;
begin
  State.NoContactRule := NoContactRule;

  for R := 0 to GRID_SIZE - 1 do
    for C := 0 to GRID_SIZE - 1 do
    begin
      State.OwnBoard[R, C] := '.';
      State.TargetBoard[R, C] := '.';
      State.ShipAt[R, C] := -1;
    end;

  SetLength(State.Ships, 5);

  State.Ships[0].Name := 'Portaaviones';
  State.Ships[0].Length := 5;
  State.Ships[1].Name := 'Acorazado';
  State.Ships[1].Length := 4;
  State.Ships[2].Name := 'Crucero';
  State.Ships[2].Length := 3;
  State.Ships[3].Name := 'Submarino';
  State.Ships[3].Length := 3;
  State.Ships[4].Name := 'Destructor';
  State.Ships[4].Length := 2;

  for R := 0 to High(State.Ships) do
  begin
    State.Ships[R].Hits := 0;
    State.Ships[R].Sunk := False;
    State.Ships[R].Placed := False;
    State.Ships[R].StartRow := -1;
    State.Ships[R].StartCol := -1;
    State.Ships[R].Horizontal := True;
  end;
end;

function CanPlaceShip(const State: TGameState; ShipIdx, StartRow,
  StartCol: integer; Horizontal: boolean; out Reason: string): boolean;
var
  Len, i, R, C: integer;
  MinR, MaxR, MinC, MaxC, Nr, Nc: integer;
begin
  Result := False;
  Reason := '';

  if (ShipIdx < 0) or (ShipIdx > High(State.Ships)) then
  begin
    Reason := 'Indice de barco invalido.';
    Exit;
  end;

  if State.Ships[ShipIdx].Placed then
  begin
    Reason := 'El barco ya esta colocado.';
    Exit;
  end;

  Len := State.Ships[ShipIdx].Length;
  if Len <= 0 then
  begin
    Reason := 'Longitud de barco invalida.';
    Exit;
  end;

  if (StartRow < 0) or (StartCol < 0) or (StartRow >= GRID_SIZE) or
    (StartCol >= GRID_SIZE) then
  begin
    Reason := 'Coordenada inicial fuera del tablero.';
    Exit;
  end;

  if Horizontal then
  begin
    if StartCol + Len > GRID_SIZE then
    begin
      Reason := 'El barco se sale por la derecha.';
      Exit;
    end;
  end
  else
  begin
    if StartRow + Len > GRID_SIZE then
    begin
      Reason := 'El barco se sale por abajo.';
      Exit;
    end;
  end;

  // 1. Comprobar solapamiento sobre las casillas del barco
  for i := 0 to Len - 1 do
  begin
    if Horizontal then
    begin
      R := StartRow;
      C := StartCol + i;
    end
    else
    begin
      R := StartRow + i;
      C := StartCol;
    end;

    if State.ShipAt[R, C] <> -1 then
    begin
      Reason := 'Solapa con otro barco.';
      Exit;
    end;
  end;

  // 2. Regla opcional de no-contacto (anillo de 1 casilla, incluidas diagonales)
  if State.NoContactRule then
  begin
    if Horizontal then
    begin
      MinR := StartRow - 1;
      MaxR := StartRow + 1;
      MinC := StartCol - 1;
      MaxC := StartCol + Len;
    end
    else
    begin
      MinR := StartRow - 1;
      MaxR := StartRow + Len;
      MinC := StartCol - 1;
      MaxC := StartCol + 1;
    end;

    for Nr := MinR to MaxR do
      for Nc := MinC to MaxC do
        if (Nr >= 0) and (Nr < GRID_SIZE) and (Nc >= 0) and (Nc < GRID_SIZE) then
          if State.ShipAt[Nr, Nc] <> -1 then
          begin
            Reason := 'Toca otro barco (regla de no-contacto).';
            Exit;
          end;
  end;

  Result := True;
end;

function PlaceShip(var State: TGameState; ShipIdx, StartRow, StartCol: integer;
  Horizontal: boolean; out Reason: string): boolean;
var
  Len, i, R, C: integer;
begin
  Result := CanPlaceShip(State, ShipIdx, StartRow, StartCol, Horizontal, Reason);
  if not Result then
    Exit;

  Len := State.Ships[ShipIdx].Length;

  for i := 0 to Len - 1 do
  begin
    if Horizontal then
    begin
      R := StartRow;
      C := StartCol + i;
    end
    else
    begin
      R := StartRow + i;
      C := StartCol;
    end;

    State.ShipAt[R, C] := ShipIdx;
    State.OwnBoard[R, C] := '#';
  end;

  State.Ships[ShipIdx].Placed := True;
  State.Ships[ShipIdx].StartRow := StartRow;
  State.Ships[ShipIdx].StartCol := StartCol;
  State.Ships[ShipIdx].Horizontal := Horizontal;

  Result := True;
end;

procedure PrintBoards(const State: TGameState);
var
  R, C: integer;
  RowChar: char;
begin
  WriteLn;
  WriteLn('      TU FLOTA (PROPIO)            RADAR (DISPAROS)');
  WriteLn('    1 2 3 4 5 6 7 8 9 10       1 2 3 4 5 6 7 8 9 10');

  for R := 0 to GRID_SIZE - 1 do
  begin
    RowChar := Chr(Ord('A') + R);

    // Tablero propio
    Write(' ', RowChar, '  ');
    for C := 0 to GRID_SIZE - 1 do
    begin
      Write(State.OwnBoard[R, C]);
      if C < GRID_SIZE - 1 then
        Write(' ');
    end;

    // Separador entre tableros
    Write('     ');

    // Tablero radar
    Write(RowChar, '  ');
    for C := 0 to GRID_SIZE - 1 do
    begin
      Write(State.TargetBoard[R, C]);
      if C < GRID_SIZE - 1 then
        Write(' ');
    end;

    WriteLn;
  end;

  WriteLn;
  WriteLn('Propio: . agua  # barco  X tocado  o fallo rival');
  WriteLn('Radar:  . sin disparo  ~ agua  * tocado  State hundido');
end;

function TryParseCoord(const Input: string; out Row, Col: integer): boolean;
var
  S: string;
  RowChar: char;
  ColNum, Code: integer;
begin
  Result := False;
  S := Trim(UpperCase(Input));
  if Length(S) < 2 then
    Exit;

  RowChar := S[1];
  if (RowChar < 'A') or (RowChar > Chr(Ord('A') + GRID_SIZE - 1)) then
    Exit;

  Val(Copy(S, 2, Length(S) - 1), ColNum, Code);
  if (Code <> 0) or (ColNum < 1) or (ColNum > GRID_SIZE) then
    Exit;

  Row := Ord(RowChar) - Ord('A');
  Col := ColNum - 1;
  Result := True;
end;

function AllShipsPlaced(const State: TGameState): boolean;
var
  i: integer;
begin
  for i := 0 to High(State.Ships) do
    if not State.Ships[i].Placed then
      Exit(False);
  Result := True;
end;

procedure AutoPlaceFleet(var State: TGameState; MaxAttemptsPerShip: Integer);
begin
  i, Row, Col, Attempts: Integer;
  Horizontal: Boolean;
  Reason: string;
begin
  for i := 0 to High(State.Ships) do
  begin
    if State.Ships[i].Placed then
      Continue;

    Attempts := 0;
    repeat
      Row := Random(GRID_SIZE);
      Col := Random(GRID_SIZE);
      Horizontal := Random(2) = 0;
      Inc(Attempts);
    until PlaceShip(State, i, Row, Col, Horizontal, Reason) or (Attempts >= MaxAttemptsPerShip);
  end;
end;

procedure PlacementPhase(var State: TGameState);
var
  i, Row, Col: integer;
  CoordStr, DirStr, Reason: string;
  Horizontal: boolean;
begin
  for i := 0 to High(State.Ships) do
  begin
    while not State.Ships[i].Placed do
    begin
      PrintBoards(State);
      WriteLn;
      WriteLn(Format('Colocar %State (longitud %d)', [State.Ships[i].Name, State.Ships[i].Length]));

      Write('Coordenada inicial (ej. B4): ');
      ReadLn(CoordStr);

      if not TryParseCoord(CoordStr, Row, Col) then
      begin
        WriteLn('Coordenada no valida.');
        Continue;
      end;

      Write('Orientacion (H = horizontal, V = vertical): ');
      ReadLn(DirStr);
      DirStr := Trim(UpperCase(DirStr));

      if DirStr = 'H' then
        Horizontal := True
      else if DirStr = 'V' then
        Horizontal := False
      else
      begin
        WriteLn('Orientacion no valida. Usa H o V.');
        Continue;
      end;

      if not PlaceShip(State, i, Row, Col, Horizontal, Reason) then
        WriteLn('No se puede colocar: ', Reason);
    end;
  end;

  PrintBoards(State);
  WriteLn('Flota completa.');
end;

end.
