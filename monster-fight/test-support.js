class QueuedDice extends Dice {
    constructor() {
        super();
        this.queue = [];
        this.defaultFace = 'energy';
        this.letters = { A: 'attack', H: 'heal', R: 'red', B: 'blue', E: 'energy', S: 'special' };
    }

    load(letters) {
        this.queue = [...letters].map(letter => this.letters[letter]);
    }

    toss() {
        return this.queue.shift() ?? this.defaultFace;
    }
}

class RuleChecks {
    constructor() {
        this.results = [];
    }

    check(description, passed) {
        this.results.push({ description, passed });
    }

    refuses(action) {
        try {
            action();
            return false;
        } catch {
            return true;
        }
    }

    startDuel(letters, firstMonster = new WawelDragon(), secondMonster = new DonkeyMonkey()) {
        const dice = new QueuedDice();
        dice.load(letters);
        const duel = new Duel(firstMonster, secondMonster, dice, new CardMarket(new CardCatalog().createCards()));
        duel.start();
        return duel;
    }

    startResolved(letters, ...monsters) {
        const duel = this.startDuel(letters, ...monsters);
        duel.finishTossing();
        return duel;
    }

    nextTurn(duel, letters) {
        duel.dice.load(letters);
        duel.endTurn();
    }

    playNextTurn(duel, letters) {
        this.nextTurn(duel, letters);
        duel.finishTossing();
    }
}
