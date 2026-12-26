class CardRuleChecks extends RuleChecks {
    run() {
        this.checkCatalog();
        this.checkBuying();
        this.checkMarket();
        this.checkSwap();
        this.checkBlowAndPulls();
        this.checkTraps();
        this.checkBreakAndTheft();
        this.checkExtraTurn();
        this.checkClawsAndExtraDie();
        this.checkShield();
        return this.results;
    }

    startShopping(cards, ...monsters) {
        const duel = this.startResolved('EEEEEE', ...monsters);
        this.offer(duel, cards);
        return duel;
    }

    offer(duel, cards) {
        duel.activePlayer.monster.energy = 20;
        duel.market.faceUp = cards;
    }

    checkCatalog() {
        const cards = new CardCatalog().createCards();
        const names = new Set(cards.map(card => card.name));
        this.check('the deck has 21 cards of 10 kinds', cards.length === 21 && names.size === 10);
    }

    checkBuying() {
        const blow = new BlowCard();
        let duel = this.startDuel('EEEEEE');
        this.offer(duel, [blow, new TrapCard(), new ClawsCard()]);
        this.check('cards cannot be bought before the dice are resolved', !duel.canBuy(blow));

        duel = this.startShopping([blow, new TrapCard(), new ClawsCard()]);
        const buyer = duel.activePlayer.monster;
        buyer.energy = 2;
        this.check('a card that is too expensive is refused', this.refuses(() => duel.buyCard(blow)) && buyer.energy === 2);
        this.check('so is a card that is not face up', this.refuses(() => duel.buyCard(new TrapCard(), { colour: 'red', field: 5 })));
        buyer.energy = 5;
        duel.buyCard(blow);
        this.check('buying takes the price from the energy', buyer.energy === 2);
    }

    checkMarket() {
        const market = new CardMarket(new CardCatalog().createCards());
        this.check('3 cards lie face up and 18 wait in the deck', market.faceUp.length === 3 && market.drawPile.length === 18);

        const blow = new BlowCard();
        const duel = this.startShopping([blow, new BreakCard(), new TheftCard()]);
        const secondBlow = new BlowCard();
        duel.market.drawPile.push(secondBlow);
        duel.buyCard(blow);
        this.check('a used card is discarded and replaced at once', duel.market.discardPile.includes(blow) && duel.market.faceUp[0] === secondBlow);
        this.check('the new card can be bought in the same turn', duel.canBuy(secondBlow));

        duel.market.drawPile = [];
        duel.market.discardPile = [new TrapCard(), new TrapCard()];
        duel.buyCard(secondBlow);
        this.check('an empty deck is made again from the discard pile', duel.market.faceUp.every(Boolean) && duel.market.drawPile.length === 2 && duel.market.discardPile.length === 0);
    }

    checkSwap() {
        const oldOffer = [new BreakCard(), new BreakCard(), new TheftCard()];
        let duel = this.startDuel('EEEEEE');
        this.offer(duel, oldOffer);
        this.check('cards cannot be swapped before the dice are resolved', this.refuses(() => duel.swapOffer()));

        duel = this.startShopping(oldOffer);
        const buyer = duel.activePlayer.monster;
        buyer.energy = 2;
        this.check('three cards nobody can buy do not block a swap', !oldOffer.some(card => duel.canBuy(card)) && duel.canSwapOffer());
        duel.swapOffer();
        this.check('a swap costs 1 energy', buyer.energy === 1);
        this.check('it replaces all 3 face-up cards', duel.market.faceUp.length === 3 && !duel.market.faceUp.some(card => oldOffer.includes(card)));
        this.check('the old cards are discarded', oldOffer.every(card => duel.market.discardPile.includes(card)));
        duel.swapOffer();
        this.check('it can be repeated while there is energy', buyer.energy === 0 && this.refuses(() => duel.swapOffer()));

        const market = new CardMarket(new CardCatalog().createCards());
        const shownCards = market.faceUp;
        market.discardPile = market.drawPile;
        market.drawPile = [];
        market.swapOffer();
        this.check('swapped cards do not come straight back when the deck runs out', !market.faceUp.some(card => shownCards.includes(card)));
    }

    checkBlowAndPulls() {
        const blow = new BlowCard();
        const bluePull = new PullCard('Blue pull', 'blue');
        const redPull = new PullCard('Red pull', 'red');
        const duel = this.startShopping([blow, bluePull, redPull]);
        const donkey = duel.opponent.monster;
        duel.buyCard(blow);
        this.check('Blow takes 2 HP', donkey.hp === donkey.maxHp - 2);
        duel.buyCard(bluePull);
        this.check('Blue pull moves only the blue indicator by 1', duel.tracks.blue.position === 7 && duel.tracks.red.position === 8);
        duel.tracks.red.position = 2;
        duel.buyCard(redPull);
        this.check('Red pull can win the game', duel.winner === duel.players[0] && duel.winReason === 'red');
    }

    checkTraps() {
        let trap = new TrapCard();
        let duel = this.startShopping([trap, new TrapCard(), new PullCard('Red pull', 'red')]);
        const [dragonPlayer, donkeyPlayer] = duel.players;
        const forbiddenFields = [1, 8, 15];
        this.check('a trap cannot lie on an edge or under the indicator', forbiddenFields.every(field => this.refuses(() => duel.buyCard(trap, { colour: 'red', field }))));
        this.check('a refused trap costs nothing', dragonPlayer.monster.energy === 20);
        duel.buyCard(trap, { colour: 'red', field: 7 });
        const secondTrap = duel.market.faceUp[1];
        this.check('two traps cannot share a field', this.refuses(() => duel.buyCard(secondTrap, { colour: 'red', field: 7 })));
        duel.buyCard(secondTrap, { colour: 'blue', field: 7 });
        this.check('but the same field of the other track is free', duel.tracks.blue.traps.length === 1);
        duel.buyCard(duel.market.faceUp[2]);
        this.check('a trap takes 1 HP from the opponent of its owner', donkeyPlayer.monster.hp === donkeyPlayer.monster.maxHp - 1 && dragonPlayer.monster.hp === dragonPlayer.monster.maxHp);
        this.check('and is removed', duel.tracks.red.traps.length === 0);

        trap = new TrapCard();
        duel = this.startShopping([trap, new BlowCard(), new BlowCard()]);
        duel.buyCard(trap, { colour: 'blue', field: 9 });
        this.playNextTurn(duel, 'BBBBEE');
        const donkey = duel.players[1].monster;
        this.check('a passed trap also works, even when the victim moves the indicator', duel.tracks.blue.position === 10 && donkey.hp === donkey.maxHp - 1);

        trap = new TrapCard();
        duel = this.startShopping([trap, new BlowCard(), new BlowCard()]);
        duel.buyCard(trap, { colour: 'blue', field: 9 });
        duel.opponent.monster.hp = 1;
        this.playNextTurn(duel, 'BBBBEE');
        this.check('a trap can knock out the monster whose turn it is', duel.winner === duel.players[0] && duel.winReason === 'knockout');
        this.check('and the indicator stops there', duel.tracks.blue.position === 9);
    }

    checkBreakAndTheft() {
        const breakCard = new BreakCard();
        const theft = new TheftCard();
        const duel = this.startShopping([breakCard, theft, new BlowCard()]);
        const dragon = duel.activePlayer.monster;
        const donkey = duel.opponent.monster;
        this.check('Break and Theft need a permanent card to take', !duel.canBuy(breakCard) && !duel.canBuy(theft));

        const claws = new ClawsCard();
        const shield = new ShieldCard();
        const extraDie = new ExtraDieCard();
        [claws, shield, extraDie].forEach(card => donkey.addCard(card));
        duel.buyCard(breakCard, { card: shield });
        this.check('Break discards the chosen card', !donkey.hasCard('Shield') && donkey.hasCard('Claws') && duel.market.discardPile.includes(shield));

        dragon.addCard(new ClawsCard());
        this.check('Theft cannot take a card the thief already has', this.refuses(() => duel.buyCard(theft, { card: claws })));
        duel.buyCard(theft, { card: extraDie });
        this.check('Theft moves the chosen card to the thief', dragon.permanentCards.includes(extraDie) && !donkey.hasCard('Extra die'));
    }

    checkExtraTurn() {
        const firstCard = new ExtraTurnCard();
        const secondCard = new ExtraTurnCard();
        const duel = this.startShopping([firstCard, secondCard, new BlowCard()]);
        duel.buyCard(firstCard);
        this.check('two extra turns cannot be bought in one turn', !duel.canBuy(secondCard));
        this.playNextTurn(duel, 'EEEEEE');
        this.check('the same player plays again', duel.activeIndex === 0 && duel.isExtraTurn);
        this.check('an extra turn cannot be bought during an extra turn', !duel.canBuy(secondCard));
        this.playNextTurn(duel, 'EEEEEE');
        this.check('then the opponent plays', duel.activeIndex === 1 && !duel.isExtraTurn);

        const donkeyCard = new ExtraTurnCard();
        const donkeyDuel = this.startResolved('SSSSSS', new DonkeyMonkey(), new WawelDragon());
        this.offer(donkeyDuel, [donkeyCard, new BlowCard(), new BlowCard()]);
        donkeyDuel.buyCard(donkeyCard);
        this.nextTurn(donkeyDuel, 'EEEEEEEE');
        this.check('Donkey Monkey uses the S bonus in the extra turn', donkeyDuel.activeIndex === 0 && donkeyDuel.pool.all.length === 8);
    }

    checkClawsAndExtraDie() {
        const claws = new ClawsCard();
        const spareClaws = new ClawsCard();
        const extraDie = new ExtraDieCard();
        const duel = this.startShopping([claws, spareClaws, extraDie]);
        const donkey = duel.opponent.monster;
        duel.buyCard(claws);
        duel.buyCard(extraDie);
        this.check('a permanent card stays with its owner', duel.activePlayer.monster.permanentCards.length === 2 && !duel.market.discardPile.includes(claws));
        this.check('nobody can have the same permanent card twice', !duel.canBuy(spareClaws));
        this.playNextTurn(duel, 'EEEEEE');
        this.nextTurn(duel, 'EEEEEEE');
        this.check('Extra die adds a white die', duel.pool.all.length === 7 && duel.pool.all[6].colour === 'white');
        duel.finishTossing();
        this.check('Claws take 1 HP even without an attack die', donkey.hp === donkey.maxHp - 1);

        const donkeyDuel = this.startResolved('SSSSSE', new DonkeyMonkey(), new WawelDragon());
        donkeyDuel.activePlayer.monster.addCard(new ExtraDieCard());
        this.playNextTurn(donkeyDuel, 'EEEEEE');
        this.nextTurn(donkeyDuel, 'EEEEEEEE');
        this.check('there are never more than 2 white dice', donkeyDuel.pool.all.length === 8);
    }

    checkShield() {
        let duel = this.startDuel('AAAEEE');
        let donkey = duel.opponent.monster;
        const shield = new ShieldCard();
        donkey.addCard(shield);
        duel.finishTossing();
        this.check('Shield blocks a whole attack and is discarded', donkey.hp === donkey.maxHp && !donkey.hasCard('Shield') && duel.market.discardPile.includes(shield));
        const blow = new BlowCard();
        this.offer(duel, [blow, new BlowCard(), new BlowCard()]);
        duel.buyCard(blow);
        this.check('the next hit counts', donkey.hp === donkey.maxHp - 2);

        const nextBlow = new BlowCard();
        const trap = new TrapCard();
        const redPull = new PullCard('Red pull', 'red');
        duel = this.startDuel('EEEEEE');
        donkey = duel.opponent.monster;
        donkey.addCard(new ShieldCard());
        duel.finishTossing();
        this.check('a turn without damage does not use up Shield', donkey.hasCard('Shield'));
        this.offer(duel, [trap, redPull, nextBlow]);
        duel.buyCard(trap, { colour: 'red', field: 7 });
        duel.buyCard(redPull);
        this.check('Shield does not stop a trap', donkey.hp === donkey.maxHp - 1 && donkey.hasCard('Shield'));
        duel.buyCard(nextBlow);
        this.check('but it stops Blow', donkey.hp === donkey.maxHp - 1 && !donkey.hasCard('Shield'));
    }
}
