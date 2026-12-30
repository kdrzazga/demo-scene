class Simulation {
    constructor(seed) {
        this.random = new SeededRandom(seed);
        this.dice = new Dice(() => this.random.next());
        this.players = [new ComputerPlayer(this.dice.faces), new ComputerPlayer(this.dice.faces)];
        this.createMonsters = [() => new WawelDragon(), () => new DonkeyMonkey()];
        this.prepareDuel = duel => duel;
        this.turnLimit = 200;
        this.report = {
            games: 0, unfinished: 0, turns: 0, firstPlayerWins: 0,
            winsByMonster: [0, 0],
            reasons: { knockout: 0, red: 0, blue: 0 },
            cards: Object.fromEntries(new CardCatalog().createCards().map(card => [card.name, { bought: 0, boughtByWinner: 0 }]))
        };
    }

    run(gameCount) {
        for (let game = 0; game < gameCount; game++) {
            this.playGame(this.report.games % 2);
        }
        return this.report;
    }

    playGame(firstIndex) {
        const order = [firstIndex, 1 - firstIndex];
        const market = new CardMarket(new CardCatalog().createCards(), () => this.random.next());
        const duel = new Duel(...order.map(index => this.createMonsters[index]()), this.dice, market);
        const purchases = this.recordPurchases(duel);
        this.prepareDuel(duel);
        duel.start();
        while (!duel.winner && duel.turnNumber < this.turnLimit) {
            this.players[order[duel.activeIndex]].playTurn(duel);
        }
        this.record(duel, order, purchases);
    }

    recordPurchases(duel) {
        const purchases = [];
        const buyCard = duel.buyCard.bind(duel);
        duel.buyCard = (card, choice) => {
            purchases.push({ name: card.name, buyer: duel.activePlayer });
            buyCard(card, choice);
        };
        return purchases;
    }

    record(duel, order, purchases) {
        this.report.games++;
        this.report.turns += duel.turnNumber;
        if (!duel.winner) {
            this.report.unfinished++;
            return;
        }
        const winnerSeat = duel.players.indexOf(duel.winner);
        this.report.firstPlayerWins += winnerSeat === 0 ? 1 : 0;
        this.report.winsByMonster[order[winnerSeat]]++;
        this.report.reasons[duel.winReason]++;
        for (const { name, buyer } of purchases) {
            this.report.cards[name].bought++;
            this.report.cards[name].boughtByWinner += buyer === duel.winner ? 1 : 0;
        }
    }
}
