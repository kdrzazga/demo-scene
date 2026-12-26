class ComputerPlayer {
    constructor(faces) {
        this.planner = new TossPlanner(faces);
        this.boardAppraiser = new BoardAppraiser();
        this.cardAppraiser = new CardAppraiser(this.boardAppraiser);
        this.energyForSwap = 5;
        this.plannedTurn = null;
        this.plan = null;
    }

    chooseKeptDice(duel) {
        if (this.plannedTurn !== duel.pool) {
            const board = this.boardAppraiser.read(duel);
            this.plan = this.planner.plan(duel.pool.all.length, duel.retossesLeft, counts => this.boardAppraiser.bestTrackChoice(board, counts).worth);
            this.plannedTurn = duel.pool;
        }
        const wanted = this.planner.keptCounts(this.plan, duel.retossesLeft, this.countFaces(duel));
        return duel.pool.faces().flatMap((face, index) => wanted[face]-- > 0 ? [index] : []);
    }

    chooseTrack(duel) {
        return this.boardAppraiser.bestTrackChoice(this.boardAppraiser.read(duel), this.countFaces(duel)).colour;
    }

    chooseTrap(duel) {
        const board = this.boardAppraiser.read(duel);
        const worthOf = ({ colour, field }) => this.cardAppraiser.worthOfTrap(board, colour, field);
        return duel.trapChoices().reduce((best, choice) => worthOf(choice) > worthOf(best) ? choice : best);
    }

    choosePurchase(duel) {
        const board = this.boardAppraiser.read(duel);
        const offers = duel.market.faceUp
            .filter(card => duel.canBuy(card))
            .flatMap(card => card.choices(duel).map(choice => ({ card, choice, profit: this.profitOf(board, card, choice) })));
        const best = offers.reduce((leader, offer) => offer.profit > leader.profit ? offer : leader, { card: null, profit: 0 });
        return best.card ? best : null;
    }

    profitOf(board, card, choice) {
        const price = this.boardAppraiser.worthOfEnergy(board.energy) - this.boardAppraiser.worthOfEnergy(board.energy - board.duel.priceOf(card));
        return this.cardAppraiser.worthOf(board, card, choice) - price;
    }

    wantsSwap(duel) {
        return duel.canSwapOffer() && duel.activePlayer.monster.energy >= this.energyForSwap;
    }

    countFaces(duel) {
        return Object.fromEntries(this.planner.faces.map(face => [face, duel.pool.count(face)]));
    }

    playTurn(duel) {
        while (duel.retossesLeft > 0) {
            const kept = this.chooseKeptDice(duel);
            if (kept.length === duel.pool.all.length) {
                break;
            }
            duel.retoss(kept);
        }
        duel.finishTossing();
        if (duel.phase === 'choosing track') {
            const colour = this.chooseTrack(duel);
            if (colour) {
                duel.chooseTrack(colour);
            } else {
                duel.skipTrackChoice();
            }
        }
        while (duel.phase === 'placing traps') {
            const { colour, field } = this.chooseTrap(duel);
            duel.placeTrap(colour, field);
        }
        this.goShopping(duel);
        if (duel.phase === 'resolved') {
            duel.endTurn();
        }
    }

    goShopping(duel) {
        while (duel.phase === 'resolved') {
            const purchase = this.choosePurchase(duel);
            if (purchase) {
                duel.buyCard(purchase.card, purchase.choice);
            } else if (this.wantsSwap(duel)) {
                duel.swapOffer();
            } else {
                return;
            }
        }
    }
}
