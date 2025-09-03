% ==============================================================================
% PROLOG CHESS ENGINE
% ==============================================================================
% A complete chess engine implementation in Prolog featuring:
% - Standard chess rules with some simplifications
% - Alpha-beta pruning minimax algorithm
% - Two AI players with different strategies
% - Visual ASCII board representation
%
% GAME RULES:
% - Standard chess rules apply with these exceptions:
%   * En passant captures are not allowed
%   * Pawns are promoted to queens only
%   * Draw by repetition or 50-move rule not implemented
%   * Kings may castle out of or through check (but not into check)
%
% COORDINATE SYSTEM:
% - Files are labeled a-h (left to right)
% - Ranks are numbered 1-8 (bottom to top for white)
% - White plays from rank 1 side, black from rank 8 side
% - Positions specified as File-Rank (e.g., e-4)
%
% BOARD REPRESENTATION:
% - List containing two state structures for castling rights
% - Followed by piece positions as piece(File-Rank, Color, Type)
% - Moves stored as move(From_File-From_Rank, To_File-To_Rank)
%
% SYSTEM REQUIREMENTS (for SWI-Prolog):
% - export LOCALSZ=284000
% - export GLOBALSZ=1500000  
% - export TRAILSZ=284000
% ==============================================================================

% Entry point declaration for bagof/3 usage
:- dynamic move/5.

% ==============================================================================
% MAIN GAME LOOP
% ==============================================================================

main :-
    write('=== PROLOG CHESS ENGINE ==='), nl,
    write('Two AI players will compete automatically'), nl,
    write('PlayerA (White) vs PlayerB (Black)'), nl, nl,
    randomize,  % Initialize random seed for evaluation noise
    init_board(InitialBoard),
    print_board(InitialBoard),
    play(InitialBoard),
    fail.
main.

% Game loop - alternates between PlayerA (white) and PlayerB (black)
play(Board) :-
    execute_command(playerA, Board, BoardAfterWhite),
    execute_command(playerB, BoardAfterWhite, BoardAfterBlack),
    play(BoardAfterBlack).
play(_).  % Fallback clause

% ==============================================================================
% BOARD INITIALIZATION
% ==============================================================================

% Initial chess board setup in standard starting position
init_board([
    state(white, WhiteKing, WhiteKingRook, WhiteQueenRook),
    state(black, BlackKing, BlackKingRook, BlackQueenRook),
    % Black pieces (rank 8)
    piece(a-8, black, rook  ), piece(b-8, black, knight),
    piece(c-8, black, bishop), piece(d-8, black, queen ),
    piece(e-8, black, king  ), piece(f-8, black, bishop),
    piece(g-8, black, knight), piece(h-8, black, rook  ),
    % Black pawns (rank 7)
    piece(a-7, black, pawn  ), piece(b-7, black, pawn  ),
    piece(c-7, black, pawn  ), piece(d-7, black, pawn  ),
    piece(e-7, black, pawn  ), piece(f-7, black, pawn  ),
    piece(g-7, black, pawn  ), piece(h-7, black, pawn  ),
    % White pieces (rank 1)
    piece(a-1, white, rook  ), piece(b-1, white, knight),
    piece(c-1, white, bishop), piece(d-1, white, queen ),
    piece(e-1, white, king  ), piece(f-1, white, bishop),
    piece(g-1, white, knight), piece(h-1, white, rook  ),
    % White pawns (rank 2)
    piece(a-2, white, pawn  ), piece(b-2, white, pawn  ),
    piece(c-2, white, pawn  ), piece(d-2, white, pawn  ),
    piece(e-2, white, pawn  ), piece(f-2, white, pawn  ),
    piece(g-2, white, pawn  ), piece(h-2, white, pawn  )
]).

% ==============================================================================
% BOARD DISPLAY
% ==============================================================================

% Print the chess board in ASCII format
print_board(Board) :-
    nl,
    draw_board(Board).

draw_board(Board) :-
    Files = [a,b,c,d,e,f,g,h],
    draw_separator,
    draw_rows(8, Files, Board),
    draw_separator,
    draw_bottom_label(Files).

draw_separator :-
    write('  +---+---+---+---+---+---+---+---+'), nl.

draw_rows(0, _, _) :- !.
draw_rows(Rank, Files, Board) :-
    write(Rank), write(' |'),
    draw_cells(Files, Rank, Board),
    nl,
    NextRank is Rank - 1,
    draw_rows(NextRank, Files, Board).

draw_cells([], _, _).
draw_cells([File|Rest], Rank, Board) :-
    ( piece_symbol(Board, File-Rank, Symbol) ->
        true
    ; Symbol = '   '
    ),
    write(Symbol), write('|'),
    draw_cells(Rest, Rank, Board).

% Convert piece type and color to display symbol
piece_symbol(Board, Square, Symbol) :-
    member(piece(Square, Color, Type), Board),
    draw_symbol(Color, Type, Draw),
    atom_length(Draw, L),
    ( L = 1 -> 
        atom_concat(' ', Draw, Temp), 
        atom_concat(Temp, ' ', Symbol)
    ; L = 2 -> 
        atom_concat(Draw, ' ', Symbol)
    ; Symbol = Draw
    ).

% Piece symbols - white pieces are plain, black pieces have asterisk
draw_symbol(white, king,   'K').
draw_symbol(white, queen,  'Q').
draw_symbol(white, rook,   'R').
draw_symbol(white, bishop, 'B').
draw_symbol(white, knight, 'N').
draw_symbol(white, pawn,   'P').
draw_symbol(black, king,   'K*').
draw_symbol(black, queen,  'Q*').
draw_symbol(black, rook,   'R*').
draw_symbol(black, bishop, 'B*').
draw_symbol(black, knight, 'N*').
draw_symbol(black, pawn,   'P*').

draw_bottom_label(Files) :-
    write('    '),
    draw_files(Files),
    nl.

draw_files([]).
draw_files([F|Rest]) :-
    write(F), write('   '),
    draw_files(Rest).

% ==============================================================================
% PLAYER DEFINITIONS
% ==============================================================================

% Player configuration
player(playerA, white).
player(playerB, black).

% Color opposition
opposite(white, black).
opposite(black, white).
opposite(playerA, playerB).
opposite(playerB, playerA).

% ==============================================================================
% COMMAND EXECUTION
% ==============================================================================

% Execute a move command for the specified player
execute_command(Move, Board, NewBoard) :-
    parse_move(Move, From, To),
    move(Board, From, To, white, _Piece),
    make_move(Board, From, To, NewBoard), !.

execute_command(Player, Board, NewBoard) :-
    respond_to(Player, Board, NewBoard), !.

execute_command(X, Board, _) :-
    write('Invalid command: '), write(X), nl,
    halt(0).

% ==============================================================================
% AI MOVE SELECTION
% ==============================================================================

% Main AI response handler
respond_to(Player, Board, OutBoard) :-
    write('Working...'), nl,
    select_move(Player, Board, From, To, Rating),
    finish_move(Player, Board, From, To, Rating, OutBoard).

% Handle game ending conditions
finish_move(Player, Board, From, To, -32000, Board) :-
    player(Player, Color),
    in_check(Board, Color),
    opposite(Player, Opponent),
    opposite(Color, OpponentColor),
    write('Checkmate! '),
    write(Opponent),
    write(' ('), write(OpponentColor), write(') wins!'), nl,
    print_board(Board),
    abort.

finish_move(Player, Board, From, To, -32000, Board) :-
    write('Stalemate - Game drawn!'), nl,
    print_board(Board),
    abort.

% Execute valid move
finish_move(Player, Board, From, To, Rating, OutBoard) :-
    player(Player, Color),
    make_move(Board, From, To, OutBoard),
    report_move(Color, OutBoard, From, To, Rating).

% Report the move made
report_move(Color, Board, From, To, Rating) :-
    nl,
    write(Color), write(' plays: '),
    write(From), write(' -> '), write(To),
    write(' (Rating: '), write(Rating), write(')'), nl,
    ( Color = black -> print_board(Board) ; true ).

% ==============================================================================
% MOVE SELECTION STRATEGIES
% ==============================================================================

% Try opening book first, then use search algorithm
select_move(Player, Board, From, To, 'BOOK') :-
    player(Player, white),
    bookA(Board, From, To), !.

select_move(Player, Board, From, To, 'BOOK') :-
    player(Player, black),
    bookB(Board, From, To), !.

select_move(Player, Board, From, To, Rating) :-
    ( player(Player, white) -> 
        ply_depthA(Depth) 
    ; ply_depthB(Depth) 
    ),
    alpha_beta(Player, Board, Player, Depth, -32000, 32000, move(From, To), Rating).

% ==============================================================================
% OPENING BOOKS
% ==============================================================================

% Simple opening book for white (PlayerA)
bookA(Board, e-2, e-4) :-
    member(piece(e-2, white, pawn), Board),
    \+ member(piece(e-4, _, _), Board), !.

% Opening book for black (PlayerB) - respond to e4 with e5
bookB(Board, e-7, e-5) :-
    member(piece(e-7, black, pawn), Board),
    member(piece(e-4, white, pawn), Board),
    \+ member(piece(e-5, _, _), Board), !.

% ==============================================================================
% EVALUATION FUNCTIONS
% ==============================================================================

% Evaluation noise level for randomization
noise_level(800).

% Search depths for each player
ply_depthA(2).  % White search depth
ply_depthB(2).  % Black search depth

% Piece values for PlayerA (white)
valueA(king,   10000).
valueA(queen,   900).
valueA(rook,    500).
valueA(knight,  300).
valueA(bishop,  300).
valueA(pawn,    100).

% Piece values for PlayerB (black) 
valueB(king,   10000).
valueB(queen,   900).
valueB(rook,    500).
valueB(knight,  300).
valueB(bishop,  300).
valueB(pawn,    100).

% Board strength evaluation for white
strengthA([], _, _, Rand) :-
    noise_level(Level), 
    random(0, Level, Number),
    Rand is Number.

strengthA([state(_, _, _, _)|Board], Color, OppositeColor, Strength) :-
    strengthA(Board, Color, OppositeColor, Strength), !.

strengthA([piece(_, Color, Type)|Board], Color, OppositeColor, Strength) :-
    valueA(Type, Value),
    strengthA(Board, Color, OppositeColor, PartialStrength),
    Strength is PartialStrength + Value, !.

strengthA([piece(_, OppositeColor, Type)|Board], Color, OppositeColor, Strength) :-
    valueA(Type, Value),
    strengthA(Board, Color, OppositeColor, PartialStrength),
    Strength is PartialStrength - Value.

% Board strength evaluation for black
strengthB([], _, _, Rand) :-
    noise_level(Level), 
    random(0, Level, Number),
    Rand is Number.

strengthB([state(_, _, _, _)|Board], Color, OppositeColor, Strength) :-
    strengthB(Board, Color, OppositeColor, Strength), !.

strengthB([piece(_, Color, Type)|Board], Color, OppositeColor, Strength) :-
    valueB(Type, Value),
    strengthB(Board, Color, OppositeColor, PartialStrength),
    Strength is PartialStrength + Value, !.

strengthB([piece(_, OppositeColor, Type)|Board], Color, OppositeColor, Strength) :-
    valueB(Type, Value),
    strengthB(Board, Color, OppositeColor, PartialStrength),
    Strength is PartialStrength - Value.

% ==============================================================================
% ALPHA-BETA SEARCH ALGORITHM
% ==============================================================================

% Main alpha-beta search entry point
alpha_beta(Player, Board, Turn, 0, Alpha, Beta, BestMove, MoveVal) :-
    player(Player, Color),
    evaluate(Board, Color, MoveVal), !.

alpha_beta(Player, Board, Turn, Depth, Alpha, Beta, BestMove, MoveVal) :-
    player(Turn, Color),
    ( player(Player, white) ->
        ( collect_movesA(Board, Color, MoveList) ->
            find_best(Player, Board, Turn, MoveList, Depth, Alpha, Beta, BestMove, MoveVal)
        ; MoveVal is -32000 
        )
    ; ( collect_movesB(Board, Color, MoveList) ->
            find_best(Player, Board, Turn, MoveList, Depth, Alpha, Beta, BestMove, MoveVal)
        ; MoveVal is -32000 
        )
    ).

% Find the best move from available moves
find_best(Player, Board, Turn, [move(From, To)|Moves], Depth, Alpha, Beta,
          BestMove, BestVal) :-
    make_move(Board, From, To, NewBoard),
    NextDepth is Depth - 1,
    opposite(Turn, NextTurn),
    alpha_beta(Player, NewBoard, NextTurn, NextDepth, Alpha, Beta, _, Val),
    ( player(Player, white) ->
        sufficientA(Player, Board, Turn, Moves, Depth, Alpha, Beta, 
                   move(From, To), Val, BestMove, BestVal)
    ; sufficientB(Player, Board, Turn, Moves, Depth, Alpha, Beta, 
                  move(From, To), Val, BestMove, BestVal)
    ).

% Alpha-beta pruning logic for white
sufficientA(Player, Board, Turn, [], Depth, Alpha, Beta, Move, Val, Move, Val) :- !.

sufficientA(Player, Board, Turn, Moves, Depth, Alpha, Beta, Move, Val, Move, Val) :-
    Player \== Turn,
    Val < Alpha, !.

sufficientA(Player, Board, Turn, Moves, Depth, Alpha, Beta, Move, Val, Move, Val) :-
    Player = Turn,
    Val > Beta, !.

sufficientA(Player, Board, Turn, Moves, Depth, Alpha, Beta, Move, Val, BestMove, BestVal) :-
    new_bounds(Player, Turn, Alpha, Beta, Val, NewAlpha, NewBeta),
    find_best(Player, Board, Turn, Moves, Depth, NewAlpha, NewBeta, Move1, Val1),
    better_of(Player, Turn, Move, Val, Move1, Val1, BestMove, BestVal).

% Alpha-beta pruning logic for black (similar to white)
sufficientB(Player, Board, Turn, [], Depth, Alpha, Beta, Move, Val, Move, Val) :- !.

sufficientB(Player, Board, Turn, Moves, Depth, Alpha, Beta, Move, Val, Move, Val) :-
    Player \== Turn,
    Val < Alpha, !.

sufficientB(Player, Board, Turn, Moves, Depth, Alpha, Beta, Move, Val, Move, Val) :-
    Player = Turn,
    Val > Beta, !.

sufficientB(Player, Board, Turn, Moves, Depth, Alpha, Beta, Move, Val, BestMove, BestVal) :-
    new_bounds(Player, Turn, Alpha, Beta, Val, NewAlpha, NewBeta),
    find_best(Player, Board, Turn, Moves, Depth, NewAlpha, NewBeta, Move1, Val1),
    better_of(Player, Turn, Move, Val, Move1, Val1, BestMove, BestVal).

% Update alpha-beta bounds
new_bounds(Player, Turn, Alpha, Beta, Val, Val, Beta) :-
    Player = Turn,
    Val > Alpha, !.

new_bounds(Player, Turn, Alpha, Beta, Val, Alpha, Val) :-
    Player \== Turn,
    Val < Beta, !.

new_bounds(_, _, Alpha, Beta, _, Alpha, Beta).

% Choose better move based on player perspective
better_of(Player, Turn, Move, Val, Move1, Val1, Move, Val) :-
    Player \== Turn,
    Val < Val1, !.

better_of(Player, Turn, Move, Val, Move1, Val1, Move, Val) :-
    Player = Turn,
    Val > Val1, !.

better_of(_, _, _, _, Move1, Val1, Move1, Val1).

% Move collection for each player
collect_movesA(Board, Color, Moves) :-
    bagof(move(From, To), Piece^move(Board, From, To, Color, Piece), Moves).

collect_movesB(Board, Color, Moves) :-
    bagof(move(From, To), Piece^move(Board, From, To, Color, Piece), Moves).

% Board evaluation
evaluate(Board, Color, Rating) :-
    ( \+ member(piece(_, Color, king), Board) -> 
        Rating is -32000
    ; opposite(Color, OppositeColor),
      ( player(playerA, Color) ->
          strengthA(Board, Color, OppositeColor, Rating)
      ; strengthB(Board, Color, OppositeColor, Rating)
      )
    ).

% ==============================================================================
% MOVE VALIDATION AND GENERATION
% ==============================================================================

% Check if a move is legal (doesn't leave king in check)
legal_move(Board, Color, From, To) :-
    move(Board, From, To, Color, Piece),
    make_move(Board, From, To, NewBoard), !,
    \+ in_check(NewBoard, Color).

% Check if king is in check
in_check(Board, Color) :-
    member(piece(KingSquare, Color, king), Board),
    opposite(Color, OppositeColor),
    move(Board, _, KingSquare, OppositeColor, _).

% Generate a move if valid
move(Board, FromFile-FromRank, ToFile-ToRank, Color, Piece) :-
    occupied_by(Board, FromFile-FromRank, Color, Piece),
    can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, Piece),
    \+ occupied_by(Board, ToFile-ToRank, Color, _).

% Check if square is occupied by specific color and piece
occupied_by(Board, File-Rank, Color, Piece) :-
    member(piece(File-Rank, Color, Piece), Board).

% ==============================================================================
% PIECE MOVEMENT RULES
% ==============================================================================

% White pawn movement
can_move(Board, File-FromRank, File-ToRank, white, pawn) :-
    plus_one(FromRank, ToRank),
    \+ occupied_by(Board, File-ToRank, _, _).

can_move(Board, File-2, File-4, white, pawn) :-
    \+ occupied_by(Board, File-3, _, _),
    \+ occupied_by(Board, File-4, _, _).

can_move(Board, FromFile-FromRank, ToFile-ToRank, white, pawn) :-
    plus_one(FromFile, ToFile), 
    plus_one(FromRank, ToRank),
    occupied_by(Board, ToFile-ToRank, black, _).

can_move(Board, FromFile-FromRank, ToFile-ToRank, white, pawn) :-
    minus_one(FromFile, ToFile), 
    plus_one(FromRank, ToRank),
    occupied_by(Board, ToFile-ToRank, black, _).

% Black pawn movement
can_move(Board, File-FromRank, File-ToRank, black, pawn) :-
    minus_one(FromRank, ToRank),
    \+ occupied_by(Board, File-ToRank, _, _).

can_move(Board, File-7, File-5, black, pawn) :-
    \+ occupied_by(Board, File-6, _, _),
    \+ occupied_by(Board, File-5, _, _).

can_move(Board, FromFile-FromRank, ToFile-ToRank, black, pawn) :-
    minus_one(FromFile, ToFile), 
    minus_one(FromRank, ToRank),
    occupied_by(Board, ToFile-ToRank, white, _).

can_move(Board, FromFile-FromRank, ToFile-ToRank, black, pawn) :-
    plus_one(FromFile, ToFile), 
    minus_one(FromRank, ToRank),
    occupied_by(Board, ToFile-ToRank, white, _).

% Knight movement (L-shaped moves)
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, knight) :-
    plus_one(FromFile, ToFile), plus_two(FromRank, ToRank).
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, knight) :-
    plus_one(FromFile, ToFile), minus_two(FromRank, ToRank).
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, knight) :-
    minus_one(FromFile, ToFile), plus_two(FromRank, ToRank).
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, knight) :-
    minus_one(FromFile, ToFile), minus_two(FromRank, ToRank).
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, knight) :-
    plus_two(FromFile, ToFile), plus_one(FromRank, ToRank).
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, knight) :-
    plus_two(FromFile, ToFile), minus_one(FromRank, ToRank).
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, knight) :-
    minus_two(FromFile, ToFile), plus_one(FromRank, ToRank).
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, knight) :-
    minus_two(FromFile, ToFile), minus_one(FromRank, ToRank).

% Bishop movement (diagonal)
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, bishop) :-
    can_step(Board,  1,  1, FromFile-FromRank, ToFile-ToRank).
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, bishop) :-
    can_step(Board,  1, -1, FromFile-FromRank, ToFile-ToRank).
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, bishop) :-
    can_step(Board, -1,  1, FromFile-FromRank, ToFile-ToRank).
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, bishop) :-
    can_step(Board, -1, -1, FromFile-FromRank, ToFile-ToRank).

% Rook movement (horizontal and vertical)
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, rook) :-
    can_step(Board,  1,  0, FromFile-FromRank, ToFile-ToRank).
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, rook) :-
    can_step(Board, -1,  0, FromFile-FromRank, ToFile-ToRank).
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, rook) :-
    can_step(Board,  0,  1, FromFile-FromRank, ToFile-ToRank).
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, rook) :-
    can_step(Board,  0, -1, FromFile-FromRank, ToFile-ToRank).

% Queen movement (combination of rook and bishop)
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, queen) :-
    can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, bishop).
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, queen) :-
    can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, rook).

% King movement (one square in any direction)
can_move(Board, File-FromRank, File-ToRank, Color, king) :-
    plus_one(FromRank, ToRank).
can_move(Board, File-FromRank, File-ToRank, Color, king) :-
    minus_one(FromRank, ToRank).
can_move(Board, FromFile-Rank, ToFile-Rank, Color, king) :-
    plus_one(FromFile, ToFile).
can_move(Board, FromFile-Rank, ToFile-Rank, Color, king) :-
    minus_one(FromFile, ToFile).
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, king) :-
    plus_one(FromFile, ToFile), minus_one(FromRank, ToRank).
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, king) :-
    plus_one(FromFile, ToFile), plus_one(FromRank, ToRank).
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, king) :-
    minus_one(FromFile, ToFile), plus_one(FromRank, ToRank).
can_move(Board, FromFile-FromRank, ToFile-ToRank, Color, king) :-
    minus_one(FromFile, ToFile), minus_one(FromRank, ToRank).

% Castling moves
can_move(Board, e-Rank, g-Rank, Color, king) :-
    not_moved(Board, Color, king),
    not_moved(Board, Color, king, rook),
    \+ occupied_by(Board, f-Rank, _, _),
    \+ occupied_by(Board, g-Rank, _, _).

can_move(Board, e-Rank, c-Rank, Color, king) :-
    not_moved(Board, Color, king),
    not_moved(Board, Color, queen, rook),
    \+ occupied_by(Board, d-Rank, _, _),
    \+ occupied_by(Board, c-Rank, _, _),
    \+ occupied_by(Board, b-Rank, _, _).

% ==============================================================================
% SLIDING PIECE MOVEMENT (ROOK, BISHOP, QUEEN)
% ==============================================================================

% Diagonal movement (up-right)
can_step(Board, 1, 1, FromFile-FromRank, ToFile-ToRank) :-
    plus_one(FromFile, ToFile),
    plus_one(FromRank, ToRank).
can_step(Board, 1, 1, FromFile-FromRank, ToFile-ToRank) :-
    plus_one(FromFile, IntermediateFile),
    plus_one(FromRank, IntermediateRank),
    \+ occupied_by(Board, IntermediateFile-IntermediateRank, _, _),
    can_step(Board, 1, 1, IntermediateFile-IntermediateRank, ToFile-ToRank).

% Horizontal movement (right)
can_step(Board, 1, 0, FromFile-Rank, ToFile-Rank) :-
    plus_one(FromFile, ToFile).
can_step(Board, 1, 0, FromFile-Rank, ToFile-Rank) :-
    plus_one(FromFile, IntermediateFile),
    \+ occupied_by(Board, IntermediateFile-Rank, _, _),
    can_step(Board, 1, 0, IntermediateFile-Rank, ToFile-Rank).

% Diagonal movement (down-right)
can_step(Board, 1, -1, FromFile-FromRank, ToFile-ToRank) :-
    plus_one(FromFile, ToFile),
    minus_one(FromRank, ToRank).
can_step(Board, 1, -1, FromFile-FromRank, ToFile-ToRank) :-
    plus_one(FromFile, IntermediateFile),
    minus_one(FromRank, IntermediateRank),
    \+ occupied_by(Board, IntermediateFile-IntermediateRank, _, _),
    can_step(Board, 1, -1, IntermediateFile-IntermediateRank, ToFile-ToRank).

% Vertical movement (up)
can_step(Board, 0, 1, File-FromRank, File-ToRank) :-
    plus_one(FromRank, ToRank).
can_step(Board, 0, 1, File-FromRank, File-ToRank) :-
    plus_one(FromRank, IntermediateRank),
    \+ occupied_by(Board, File-IntermediateRank, _, _),
    can_step(Board, 0, 1, File-IntermediateRank, File-ToRank).

% Vertical movement (down)
can_step(Board, 0, -1, File-FromRank, File-ToRank) :-
    minus_one(FromRank, ToRank).
can_step(Board, 0, -1, File-FromRank, File-ToRank) :-
    minus_one(FromRank, IntermediateRank),
    \+ occupied_by(Board, File-IntermediateRank, _, _),
    can_step(Board, 0, -1, File-IntermediateRank, File-ToRank).

% Diagonal movement (up-left)
can_step(Board, -1, 1, FromFile-FromRank, ToFile-ToRank) :-
    minus_one(FromFile, ToFile),
    plus_one(FromRank, ToRank).
can_step(Board, -1, 1, FromFile-FromRank, ToFile-ToRank) :-
    minus_one(FromFile, IntermediateFile),
    plus_one(FromRank, IntermediateRank),
    \+ occupied_by(Board, IntermediateFile-IntermediateRank, _, _),
    can_step(Board, -1, 1, IntermediateFile-IntermediateRank, ToFile-ToRank).

% Horizontal movement (left)
can_step(Board, -1, 0, FromFile-Rank, ToFile-Rank) :-
    minus_one(FromFile, ToFile).
can_step(Board, -1, 0, FromFile-Rank, ToFile-Rank) :-
    minus_one(FromFile, IntermediateFile),
    \+ occupied_by(Board, IntermediateFile-Rank, _, _),
    can_step(Board, -1, 0, IntermediateFile-Rank, ToFile-Rank).

% Diagonal movement (down-left)
can_step(Board, -1, -1, FromFile-FromRank, ToFile-ToRank) :-
    minus_one(FromFile, ToFile),
    minus_one(FromRank, ToRank).
can_step(Board, -1, -1, FromFile-FromRank, ToFile-ToRank) :-
    minus_one(FromFile, IntermediateFile),
    minus_one(FromRank, IntermediateRank),
    \+ occupied_by(Board, IntermediateFile-IntermediateRank, _, _),
    can_step(Board, -1, -1, IntermediateFile-IntermediateRank, ToFile-ToRank).

% ==============================================================================
% MOVE EXECUTION
% ==============================================================================

% Execute a move on the board
make_move(Board, From, To, OutBoard) :-
    make_move(Board, From, To, Color, Type, NewBoard),
    update_state(NewBoard, From, Color, Type, UpdatedBoard),
    check_castling(UpdatedBoard, From, To, Color, Type, OutBoard).

% Handle pawn promotion
make_move([], From, File-8, white, pawn, [piece(File-8, white, queen)]).
make_move([], From, File-1, black, pawn, [piece(File-1, black, queen)]).

% Basic move execution
make_move([], From, To, Color, Type, [piece(To, Color, Type)]).

make_move([piece(From, Color, Type)|Board], From, To, Color, Type, OutBoard) :-
    make_move(Board, From, To, Color, Type, OutBoard).

make_move([piece(To, _, _)|Board], From, To, Color, Type, OutBoard) :-
    make_move(Board, From, To, Color, Type, OutBoard).

make_move([Piece|Board], From, To, Color, Type, [Piece|OutBoard]) :-
    make_move(Board, From, To, Color, Type, OutBoard).

% Handle castling rook movement
check_castling(Board, e-Rank, g-Rank, Color, king, OutBoard) :-
    make_move(Board, h-Rank, f-Rank, Color, rook, OutBoard).

check_castling(Board, e-Rank, c-Rank, Color, king, OutBoard) :-
    make_move(Board, a-Rank, d-Rank, Color, rook, OutBoard).

check_castling(Board, _, _, _, _, Board).

% ==============================================================================
% CASTLING RIGHTS TRACKING
% ==============================================================================

% Check if piece hasn't moved (for castling)
not_moved(Board, Color, king) :-
    member(state(Color, King, _, _), Board),
    var(King).

not_moved(Board, Color, king, rook) :-
    member(state(Color, _, KingRook, _), Board),
    var(KingRook).

not_moved(Board, Color, queen, rook) :-
    member(state(Color, _, _, QueenRook), Board),
    var(QueenRook).

% Update castling state when pieces move
update_state(Board, From, Color, king, UpdatedBoard) :-
    select(state(Color, _, KR, QR), Board, state(Color, king_moved, KR, QR), UpdatedBoard).

update_state(Board, h-Rank, Color, rook, UpdatedBoard) :-
    select(state(Color, K, _, QR), Board, state(Color, K, king_rook_moved, QR), UpdatedBoard).

update_state(Board, a-Rank, Color, rook, UpdatedBoard) :-
    select(state(Color, K, KR, _), Board, state(Color, K, KR, queen_rook_moved), UpdatedBoard).

update_state(Board, _, _, _, Board).

% ==============================================================================
% INPUT PARSING
% ==============================================================================

% Parse square notation (e.g., 'e4' -> e-4)
parse_square(Square, File-Rank) :-
    atom_codes(Square, [FileCode, RankCode]),
    atom_codes(File, [FileCode]),
    number_codes(Rank, [RankCode]),
    on_board(File-Rank).

% Parse move notation (e.g., 'e2e4' -> e-2, e-4)
parse_move(Move, FromFile-FromRank, ToFile-ToRank) :-
    atom_codes(Move, [FF, FR, TF, TR]),
    atom_codes(FromFile, [FF]),
    number_codes(FromRank, [FR]),
    atom_codes(ToFile, [TF]),
    number_codes(ToRank, [TR]),
    on_board(FromFile-FromRank),
    on_board(ToFile-ToRank).

% Validate board coordinates
on_board(File-Rank) :-
    member(File, [a, b, c, d, e, f, g, h]),
    member(Rank, [1, 2, 3, 4, 5, 6, 7, 8]).

% ==============================================================================
% COORDINATE ARITHMETIC
% ==============================================================================

% File/rank increment operations
plus_one(1, 2).  plus_one(2, 3).  plus_one(3, 4).  plus_one(4, 5).
plus_one(5, 6).  plus_one(6, 7).  plus_one(7, 8).

plus_one(a, b).  plus_one(b, c).  plus_one(c, d).  plus_one(d, e).
plus_one(e, f).  plus_one(f, g).  plus_one(g, h).

minus_one(X, Y) :- plus_one(Y, X).

plus_two(1, 3).  plus_two(2, 4).  plus_two(3, 5).  
plus_two(4, 6).  plus_two(5, 7).  plus_two(6, 8).

plus_two(a, c).  plus_two(b, d).  plus_two(c, e).
plus_two(d, f).  plus_two(e, g).  plus_two(f, h).

minus_two(X, Y) :- plus_two(Y, X).

% ==============================================================================
% UTILITY PREDICATES
% ==============================================================================

% Custom member predicate
mymember(X, [X|_]).
mymember(X, [_|List]) :-
    mymember(X, List).

% Convert between character codes and numbers
number_codes(Number, [Code]) :-
    Code >= 48, Code =< 57,
    Number is Code - 48.

% ==============================================================================
% END OF CHESS ENGINE
% ==============================================================================
