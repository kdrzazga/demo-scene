class CardAppraiser {
    constructor(boardAppraiser) {
        this.boardAppraiser = boardAppraiser;
        this.turnsPerHp = 0.4;
        this.clawsWorthPerTurn = 0.95;
        this.extraDieWorthPerTurn = 0.7;
        this.extraTurnWorth = 5;
        this.trapChances = [0, 0.45, 0.25, 0.1];
        this.farTrapChance = 0.05;
        this.adjustments = {};
        this.appraisals = {
            'Trap': (board, { colour, field }) => this.worthOfTrap(board, colour, field),
            'Blow': board => this.gain(board, this.boardAppraiser.afterHit(board, new BlowCard().damage)),
            'Blue pull': board => this.gain(board, this.boardAppraiser.afterMove(board, 'blue', 1)),
            'Red pull': board => this.gain(board, this.boardAppraiser.afterMove(board, 'red', 1)),
            'Break': (board, { card }) => this.worthOfPermanent(board, card),
            'Theft': (board, { card }) => 2 * this.worthOfPermanent(board, card),
            'Extra turn': () => this.extraTurnWorth,
            'Shield': (board, choice, card) => this.worthOfPermanent(board, card),
            'Extra die': (board, choice, card) => this.worthOfPermanent(board, card),
            'Claws': (board, choice, card) => this.worthOfPermanent(board, card)
        };
    }

    worthOf(board, card, choice) {
        return this.appraisals[card.name](board, choice, card) + (this.adjustments[card.name] ?? 0);
    }

    gain(before, after) {
        return this.boardAppraiser.worthOf(after) - this.boardAppraiser.worthOf(before);
    }

    worthOfTrap(board, colour, field) {
        const distance = Math.abs(field - board[colour]);
        const chance = this.trapChances[distance] ?? this.farTrapChance;
        return chance * Math.min(5, this.gain(board, { ...board, rivalHp: board.rivalHp - 1 }));
    }

    worthOfPermanent(board, card) {
        const turnsLeft = 1 + this.turnsPerHp * Math.min(board.ownHp, board.rivalHp);
        return turnsLeft * (card.extraAttack * this.clawsWorthPerTurn + card.extraWhiteDice * this.extraDieWorthPerTurn)
            + (card.blocksHit ? this.boardAppraiser.shieldWorth : 0);
    }
}
