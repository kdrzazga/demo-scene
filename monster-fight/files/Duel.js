class Duel {
    constructor(firstMonster, secondMonster, dice, market) {
        this.players = [
            { monster: firstMonster, direction: -1 },
            { monster: secondMonster, direction: 1 }
        ];
        this.dice = dice;
        this.market = market;
        this.tracks = { red: new Track('red'), blue: new Track('blue') };
        this.redDiceCount = 6;
        this.maxWhiteDice = 2;
        this.normalRetosses = 2;
        this.openingPenalty = 1;
        this.secondPlayerEnergy = 1;
        this.trapDamage = 1;
        this.swapCost = 1;
        this.turnNumber = 0;
        this.activeIndex = 0;
        this.pool = null;
        this.retossesLeft = 0;
        this.hasExtraTurnComing = false;
        this.isExtraTurn = false;
        this.trapsToPlace = 0;
        this.phase = 'waiting';
        this.winner = null;
        this.winReason = null;
    }

    get activePlayer() {
        return this.players[this.activeIndex];
    }

    get opponent() {
        return this.players[1 - this.activeIndex];
    }

    start() {
        this.requirePhase('waiting');
        this.opponent.monster.gainEnergy(this.secondPlayerEnergy);
        this.beginTurn();
    }

    beginTurn() {
        this.turnNumber++;
        const { monster } = this.activePlayer;
        const { extraTosses, whiteDice } = monster.takeTurnBonus();
        const whiteDiceCount = Math.min(this.maxWhiteDice, whiteDice + monster.extraWhiteDice());
        const penalty = this.turnNumber === 1 ? this.openingPenalty : 0;
        this.retossesLeft = Math.max(0, this.normalRetosses + extraTosses - penalty - monster.lostRetosses);
        monster.lostRetosses = 0;
        this.pool = new DicePool(this.dice, this.redDiceCount, whiteDiceCount);
        this.phase = 'tossing';
    }

    retoss(keptIndexes) {
        this.requirePhase('tossing');
        if (this.retossesLeft === 0) {
            throw new Error('No re-tosses left');
        }
        this.retossesLeft--;
        this.pool.retoss(keptIndexes);
    }

    finishTossing() {
        this.requirePhase('tossing');
        const specialCount = this.pool.count('special');
        const { monster } = this.activePlayer;
        const rival = this.opponent.monster;
        monster.storeSpecial(specialCount);
        monster.cardDiscount = monster.discountFor(specialCount);
        rival.lostRetosses = Math.max(rival.lostRetosses, monster.gazeFor(specialCount));
        this.trapsToPlace = monster.trapsFor(specialCount);
        this.drainOpponent(monster.drainFor(specialCount));
        if (monster.canMoveTrack(specialCount)) {
            this.phase = 'choosing track';
        } else if (this.trapsToPlace > 0) {
            this.phase = 'placing traps';
        } else {
            this.resolveDice();
        }
    }

    chooseTrack(colour) {
        this.requirePhase('choosing track');
        this.moveIndicator(this.tracks[colour], 1);
        this.resolveDice();
    }

    skipTrackChoice() {
        this.requirePhase('choosing track');
        this.resolveDice();
    }

    drainOpponent(amount) {
        this.hitOpponent(amount);
        this.activePlayer.monster.heal(amount);
    }

    trapChoices() {
        return Object.values(this.tracks).flatMap(track =>
            track.fieldsFreeForTrap().map(field => ({ colour: track.colour, field })));
    }

    placeTrap(colour, field) {
        this.requirePhase('placing traps');
        if (!this.tracks[colour].fieldsFreeForTrap().includes(field)) {
            throw new Error(`No trap can be set on ${colour} field ${field}`);
        }
        this.tracks[colour].setTrap(field, this.activePlayer);
        this.trapsToPlace--;
        if (this.trapsToPlace === 0) {
            this.resolveDice();
        }
    }

    skipTraps() {
        this.requirePhase('placing traps');
        this.trapsToPlace = 0;
        this.resolveDice();
    }

    endTurn() {
        this.requirePhase('resolved');
        this.isExtraTurn = this.hasExtraTurnComing;
        this.hasExtraTurnComing = false;
        if (!this.isExtraTurn) {
            this.activeIndex = 1 - this.activeIndex;
        }
        this.beginTurn();
    }

    priceOf(card) {
        return Math.max(0, card.cost - this.activePlayer.monster.cardDiscount);
    }

    canBuy(card) {
        return this.phase === 'resolved'
            && this.market.faceUp.includes(card)
            && this.activePlayer.monster.energy >= this.priceOf(card)
            && card.choices(this).length > 0;
    }

    buyCard(card, choice = {}) {
        if (!this.canBuy(card)) {
            throw new Error(`${card.name} cannot be bought now`);
        }
        if (!this.isValidChoice(card, choice)) {
            throw new Error(`Invalid choice for ${card.name}`);
        }
        this.activePlayer.monster.payEnergy(this.priceOf(card));
        this.activePlayer.monster.cardDiscount = 0;
        card.play(this, choice);
        if (!card.isPermanent) {
            this.market.discard(card);
        }
        this.market.replace(card);
    }

    canSwapOffer() {
        return this.phase === 'resolved' && this.activePlayer.monster.energy >= this.swapCost;
    }

    swapOffer() {
        if (!this.canSwapOffer()) {
            throw new Error('The face-up cards cannot be swapped now');
        }
        this.activePlayer.monster.payEnergy(this.swapCost);
        this.market.swapOffer();
    }

    isValidChoice(card, choice) {
        return card.choices(this).some(option => Object.keys(option).every(key => option[key] === choice[key]));
    }

    resolveDice() {
        const resolutions = [
            () => this.moveByDice(this.tracks.red),
            () => this.moveByDice(this.tracks.blue),
            () => this.activePlayer.monster.heal(this.pool.count('heal')),
            () => this.hitOpponent(this.pool.count('attack') + this.activePlayer.monster.extraAttack()),
            () => this.activePlayer.monster.gainEnergy(this.pool.count('energy'))
        ];
        for (const resolve of resolutions) {
            if (this.winner) {
                return;
            }
            resolve();
        }
        if (!this.winner) {
            this.phase = 'resolved';
        }
    }

    moveByDice(track) {
        this.moveIndicator(track, track.fieldsFor(this.pool.count(track.colour)));
    }

    moveIndicator(track, fields) {
        const { direction } = this.activePlayer;
        for (let moved = 0; moved < fields && !this.winner; moved++) {
            track.step(direction);
            if (track.isAtEdge(direction)) {
                this.declareWinner(this.activePlayer, track.colour);
            }
            const trap = track.springTrap();
            if (trap) {
                this.takeHpFrom(this.rivalOf(trap.owner), this.trapDamage);
            }
        }
    }

    hitOpponent(damage) {
        if (damage === 0) {
            return;
        }
        const shield = this.opponent.monster.findShield();
        if (shield) {
            this.discardPermanent(this.opponent, shield);
        } else {
            this.takeHpFrom(this.opponent, damage);
        }
    }

    takeHpFrom(player, damage) {
        player.monster.wound(damage);
        if (player.monster.isDead()) {
            this.declareWinner(this.rivalOf(player), 'knockout');
        }
    }

    discardPermanent(player, card) {
        player.monster.removeCard(card);
        this.market.discard(card);
    }

    rivalOf(player) {
        return this.players.find(candidate => candidate !== player);
    }

    declareWinner(player, reason) {
        this.winner = player;
        this.winReason = reason;
        this.phase = 'over';
    }

    requirePhase(phase) {
        if (this.phase !== phase) {
            throw new Error(`Expected phase "${phase}", but the duel is in "${this.phase}"`);
        }
    }
}
