# Prolog Chess Engine

A complete chess game implementation in Prolog featuring two AI players that compete automatically using minimax with alpha-beta pruning.

## Features

- **Complete Chess Rules**: Standard chess rules with some simplifications
- **AI vs AI**: Two computer players (PlayerA/White vs PlayerB/Black) compete automatically
- **Minimax Algorithm**: Alpha-beta pruning for efficient move searching
- **Visual Board**: ASCII art representation of the chess board
- **Opening Book**: Basic opening moves for both players
- **Castling Support**: King and queen-side castling with proper validation
- **Pawn Promotion**: Automatic promotion to queen

## Game Rules & Simplifications

The engine implements standard chess rules with these exceptions:

- **No En Passant**: En passant pawn captures are not supported
- **Queen Promotion Only**: Pawns always promote to queens
- **No Draw Rules**: 50-move rule and repetition draws not implemented
- **Castling Exception**: Kings may castle out of or through check (but not into check)

## Requirements

- **SWI-Prolog** or compatible Prolog system
- Recommended memory settings for optimal performance:
  ```bash
  export LOCALSZ=284000
  export GLOBALSZ=1500000
  export TRAILSZ=284000
  ```

## Installation & Usage

1. **Clone the repository**:
   ```bash
   git clone https://github.com/zznazzy/prolog-chess-.git
   cd prolog-chess-engine
   ```

2. **Run with SWI-Prolog**:
   ```bash
   swipl -s chess.pl
   ```

3. **Start the game**:
   ```prolog
   ?- main.
   ```

The game will start automatically with PlayerA (White) and PlayerB (Black) competing. The board is displayed after each Black move.

## Board Representation

### Coordinate System
- **Files**: a-h (left to right)
- **Ranks**: 1-8 (bottom to top from White's perspective)
- **Notation**: Positions written as `File-Rank` (e.g., `e-4`)

### Visual Display
```
  +---+---+---+---+---+---+---+---+
8 |R* |N* |B* |Q* |K* |B* |N* |R* |
  +---+---+---+---+---+---+---+---+
7 |P* |P* |P* |P* |P* |P* |P* |P* |
  +---+---+---+---+---+---+---+---+
6 |   |   |   |   |   |   |   |   |
  +---+---+---+---+---+---+---+---+
5 |   |   |   |   |   |   |   |   |
  +---+---+---+---+---+---+---+---+
4 |   |   |   |   |   |   |   |   |
  +---+---+---+---+---+---+---+---+
3 |   |   |   |   |   |   |   |   |
  +---+---+---+---+---+---+---+---+
2 | P | P | P | P | P | P | P | P |
  +---+---+---+---+---+---+---+---+
1 | R | N | B | Q | K | B | N | R |
  +---+---+---+---+---+---+---+---+
    a   b   c   d   e   f   g   h
```

**Piece Symbols**:
- White: `K Q R B N P`
- Black: `K* Q* R* B* N* P*`

## Architecture

### Core Components

1. **Game Loop** (`play/1`): Alternates between players automatically
2. **Move Generation** (`move/5`): Generates all legal moves for a position
3. **Alpha-Beta Search** (`alpha_beta/7`): Minimax with pruning for move selection
4. **Board Evaluation** (`strengthA/4`, `strengthB/4`): Position evaluation functions
5. **Move Execution** (`make_move/4`): Applies moves to the board state

### AI Players

- **PlayerA (White)**: Search depth 2, uses `strengthA` evaluation
- **PlayerB (Black)**: Search depth 2, uses `strengthB` evaluation
- Both players have identical piece values and search algorithms
- Small random noise added to evaluations for variety

### Piece Values
```prolog
King:   10000 points
Queen:   900 points
Rook:    500 points
Knight:  300 points
Bishop:  300 points
Pawn:    100 points
```

## Technical Details

### Data Structures

**Board Representation**:
```prolog
[
  state(white, WhiteKing, WhiteKingRook, WhiteQueenRook),
  state(black, BlackKing, BlackKingRook, BlackQueenRook),
  piece(a-1, white, rook),
  piece(b-1, white, knight),
  % ... more pieces
]
```

**Move Representation**:
```prolog
move(FromFile-FromRank, ToFile-ToRank)
```

### Search Algorithm

The engine uses **minimax with alpha-beta pruning**:
- **Search Depth**: 2 plies for both players
- **Evaluation**: Material balance + small random component
- **Pruning**: Alpha-beta cutoffs for efficiency
- **Move Ordering**: No special ordering (could be improved)

### Opening Book

Simple opening moves are hardcoded:
- **White**: e2-e4 (King's pawn opening)
- **Black**: e7-e5 (responding to e4)

## Sample Game Output

```
=== PROLOG CHESS ENGINE ===
Two AI players will compete automatically
PlayerA (White) vs PlayerB (Black)

Working...
white plays: e-2 -> e-4 (Rating: BOOK)

Working...
black plays: e-7 -> e-5 (Rating: BOOK)

  +---+---+---+---+---+---+---+---+
8 |R* |N* |B* |Q* |K* |B* |N* |R* |
  +---+---+---+---+---+---+---+---+
7 |P* |P* |P* |P* |   |P* |P* |P* |
  +---+---+---+---+---+---+---+---+
6 |   |   |   |   |   |   |   |   |
  +---+---+---+---+---+---+---+---+
5 |   |   |   |   |P* |   |   |   |
  +---+---+---+---+---+---+---+---+
4 |   |   |   |   | P |   |   |   |
  +---+---+---+---+---+---+---+---+
3 |   |   |   |   |   |   |   |   |
  +---+---+---+---+---+---+---+---+
2 | P | P | P | P |   | P | P | P |
  +---+---+---+---+---+---+---+---+
1 | R | N | B | Q | K | B | N | R |
  +---+---+---+---+---+---+---+---+
    a   b   c   d   e   f   g   h
```

## Customization

### Modifying Search Depth
```prolog
ply_depthA(3).  % Increase White's search depth
ply_depthB(4).  % Increase Black's search depth
```

### Adjusting Piece Values
```prolog
valueA(queen, 950).  % Make queen slightly more valuable
valueB(knight, 320). % Slight knight bonus for Black
```

### Adding Opening Moves
```prolog
bookA(Board, d-2, d-4) :-  % Add Queen's pawn opening
    member(piece(d-2, white, pawn), Board),
    \+ member(piece(d-4, _, _), Board), !.
```
