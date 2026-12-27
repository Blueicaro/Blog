program Battleship;

uses
  sysutils,
  Battleship.Core;

  procedure PlacementPhase(var S: TGameState);
  var
    i, Row, Col: integer;
    CoordStr, DirStr, Reason: string;
    Horizontal: boolean;
  begin
    for i := 0 to High(S.Ships) do
    begin
      while not S.Ships[i].Placed do
      begin
        PrintBoards(S);
        WriteLn;
        WriteLn(Format('Colocar %s (longitud %d) - escribe AUTO para aleatorio',
          [S.Ships[i].Name, S.Ships[i].Length]));

        Write('Coordenada inicial (ej. B4): ');
        ReadLn(CoordStr);
        CoordStr := Trim(UpperCase(CoordStr));

        if CoordStr = 'AUTO' then
        begin
          AutoPlaceFleet(S);
          Exit;
        end;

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

        if not PlaceShip(S, i, Row, Col, Horizontal, Reason) then
          WriteLn('No se puede colocar: ', Reason);
      end;
    end;
  end;

  procedure AutoPlaceFleet(var S: TGameState);
  var
    i, Row, Col, Attempts: integer;
    Horizontal: boolean;
    Reason: string;
  begin
    for i := 0 to High(S.Ships) do
    begin
      if S.Ships[i].Placed then
        Continue;

      Attempts := 0;
      repeat
        Row := Random(GRID_SIZE);
        Col := Random(GRID_SIZE);
        Horizontal := Random(2) = 0;
        Inc(Attempts);
      until PlaceShip(S, i, Row, Col, Horizontal, Reason) or (Attempts > 2000);
    end;
  end;

var
  Game: TGameState;
begin
  Randomize;
  InitGame(Game, True);

  PlacementPhase(Game);
  PrintBoards(Game);

  if AllShipsPlaced(Game) then
    WriteLn('Fase de despliegue cerrada. Listo para la partida (o para READY en LAN).');
end.
