class BoardAppraiser {
    constructor() {
        this.victoryWorth = 1000;
        this.dangerWorth = 4;
        this.fieldWorth = 0.7;
        this.edgeWorth = 8;
        this.energyWorth = 0.8;
        this.usefulEnergy = 9;
        this.surplusEnergyWorth = 0.2;
        this.tossWorth = 0.9;
        this.whiteDieWorth = 0.7;
        this.shieldWorth = 2.2;
        this.freeTrapWorth = 0.6;
    }

    read(duel) {
        const { monster, direction } = duel.activePlayer;
        const rival = duel.opponent.monster;
        return {
            duel, direction, monster,
            extraAttack: monster.extraAttack(),
            ownHp: monster.hp,
            rivalHp: rival.hp,
            isRivalShielded: Boolean(rival.findShield()),
            energy: monster.energy,
            bonus: monster.nextTurnBonus,
            red: duel.tracks.red.position,
            blue: duel.tracks.blue.position,
            powerWorth: 0,
            isWon: false
        };
    }

    afterMove(board, colour, fields) {
        const after = { ...board };
        this.applyMove(after, colour, fields);
        return after;
    }

    afterHit(board, damage) {
        const after = { ...board };
        this.applyHit(after, damage);
        return after;
    }

    afterDice(board, counts) {
        const { duel, monster } = board;
        const after = { ...board };
        const drain = monster.drainFor(counts.special);
        this.applyHit(after, drain);
        after.ownHp = Math.min(monster.maxHp, after.ownHp + drain);
        after.powerWorth = monster.gazeFor(counts.special) * this.tossWorth
            + monster.discountFor(counts.special) * this.energyWorth
            + monster.trapsFor(counts.special) * this.freeTrapWorth;
        this.applyMove(after, 'red', duel.tracks.red.fieldsFor(counts.red));
        this.applyMove(after, 'blue', duel.tracks.blue.fieldsFor(counts.blue));
        if (!this.isDecided(after)) {
            this.applyHit(after, counts.attack + board.extraAttack);
            after.ownHp = Math.min(monster.maxHp, after.ownHp + counts.heal);
            after.energy += counts.energy;
            after.bonus = monster.bonusFor(counts.special);
        }
        return after;
    }

    applyMove(board, colour, fields) {
        const track = board.duel.tracks[colour];
        for (let step = 0; step < fields && !this.isDecided(board); step++) {
            board[colour] += board.direction;
            if (board[colour] === 1 || board[colour] === track.fieldCount) {
                board.isWon = true;
            }
            const trap = track.traps.find(({ field }) => field === board[colour]);
            if (trap) {
                board[trap.owner === board.duel.activePlayer ? 'rivalHp' : 'ownHp'] -= board.duel.trapDamage;
            }
        }
    }

    applyHit(board, damage) {
        if (damage === 0) {
            return;
        }
        if (board.isRivalShielded) {
            board.isRivalShielded = false;
        } else {
            board.rivalHp -= damage;
        }
    }

    bestTrackChoice(board, counts) {
        const best = { colour: null, worth: this.worthOf(this.afterDice(board, counts)) };
        if (board.monster.canMoveTrack(counts.special)) {
            for (const colour of ['red', 'blue']) {
                const moved = this.afterMove(board, colour, 1);
                const worth = this.worthOf(this.isDecided(moved) ? moved : this.afterDice(moved, counts));
                if (worth > best.worth) {
                    best.colour = colour;
                    best.worth = worth;
                }
            }
        }
        return best;
    }

    isDecided(board) {
        return board.isWon || board.rivalHp <= 0 || board.ownHp <= 0;
    }

    worthOf(board) {
        if (board.isWon || board.rivalHp <= 0) {
            return this.victoryWorth;
        }
        if (board.ownHp <= 0) {
            return -this.victoryWorth;
        }
        return this.worthOfHp(board.ownHp) - this.worthOfHp(board.rivalHp)
            + this.worthOfTrack(board, 'red') + this.worthOfTrack(board, 'blue')
            + this.worthOfEnergy(board.energy)
            + board.bonus.extraTosses * this.tossWorth + board.bonus.whiteDice * this.whiteDieWorth
            + board.powerWorth
            - (board.isRivalShielded ? this.shieldWorth : 0);
    }

    worthOfHp(hp) {
        return hp - this.dangerWorth / hp;
    }

    worthOfTrack(board, colour) {
        const { fieldCount } = board.duel.tracks[colour];
        const fieldsToOwnEdge = board.direction < 0 ? board[colour] - 1 : fieldCount - board[colour];
        const fieldsToRivalEdge = fieldCount - 1 - fieldsToOwnEdge;
        return this.fieldWorth * (fieldsToRivalEdge - fieldsToOwnEdge) / 2
            + this.edgeWorth * (1 / fieldsToOwnEdge - 1 / fieldsToRivalEdge);
    }

    worthOfEnergy(energy) {
        return Math.min(energy, this.usefulEnergy) * this.energyWorth
            + Math.max(0, energy - this.usefulEnergy) * this.surplusEnergyWorth;
    }
}
