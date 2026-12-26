class DuelRuleChecks extends RuleChecks {
    run() {
        this.checkDice();
        this.checkSetup();
        this.checkTossing();
        this.checkIndicators();
        this.checkHealthAndEnergy();
        this.checkWawelDragon();
        this.checkDonkeyMonkey();
        this.checkOtherMonsters();
        this.checkVictory();
        return this.results;
    }

    checkDice() {
        const lowest = new Dice(() => 0);
        const highest = new Dice(() => 0.9999);
        this.check('a die has 6 different faces', new Set(lowest.faces).size === 6);
        this.check('the lowest and highest random values are valid faces', lowest.toss() === 'attack' && highest.toss() === 'special');
    }

    checkSetup() {
        const duel = this.startDuel('EEEEEE');
        const [dragon, donkey] = duel.players.map(player => player.monster);
        const hpDifference = Math.abs(dragon.maxHp - donkey.maxHp);
        this.check('the monsters have similar but not equal HP', hpDifference > 0 && hpDifference <= 2);
        const tracks = Object.values(duel.tracks);
        this.check('both indicators start in the middle of 15 fields', tracks.every(track => track.fieldCount === 15 && track.position === 8));
        this.check('a normal turn uses 6 red dice', duel.pool.all.length === 6 && duel.pool.all.every(die => die.colour === 'red'));
    }

    checkTossing() {
        const duel = this.startDuel('AAAEEE');
        this.check('the first player has 1 re-toss on the first turn', duel.retossesLeft === 1);
        duel.dice.load('HHH');
        duel.retoss([0, 1, 2]);
        this.check('kept dice stay, the others are tossed again', duel.pool.count('attack') === 3 && duel.pool.count('heal') === 3);
        this.check('there is no toss beyond the limit', this.refuses(() => duel.retoss([])));
        this.check('the turn cannot end before the dice are resolved', this.refuses(() => duel.endTurn()));
        duel.finishTossing();
        this.nextTurn(duel, 'EEEEEE');
        this.check('the turn passes to the opponent', duel.activeIndex === 1);
        this.check('who has 2 re-tosses', duel.retossesLeft === 2);
        duel.finishTossing();
        this.nextTurn(duel, 'EEEEEE');
        this.check('the first player also has 2 from the second turn on', duel.activeIndex === 0 && duel.retossesLeft === 2);
    }

    checkIndicators() {
        const track = new Track('red');
        const fields = [0, 1, 2, 3, 4, 5, 6, 7, 8].map(count => track.fieldsFor(count));
        this.check('0-2 dice move an indicator 0 fields, 3-8 dice move it 1-6', fields.join() === '0,0,0,1,2,3,4,5,6');

        const duel = this.startResolved('RRRBBE');
        this.check('3 red dice pull red by 1, 2 blue dice do nothing', duel.tracks.red.position === 7 && duel.tracks.blue.position === 8);
        this.playNextTurn(duel, 'BBBBRR');
        this.check('the second player pulls the other way', duel.tracks.blue.position === 10 && duel.tracks.red.position === 7);
    }

    checkHealthAndEnergy() {
        const duel = this.startDuel('AAHHHE');
        const [dragon, donkey] = duel.players.map(player => player.monster);
        dragon.hp = dragon.maxHp - 6;
        duel.finishTossing();
        this.check('each attack die takes 1 HP', donkey.hp === donkey.maxHp - 2);
        this.check('each heal die gives 1 HP', dragon.hp === dragon.maxHp - 3);
        this.playNextTurn(duel, 'EEEEEE');
        this.playNextTurn(duel, 'HHHHEE');
        this.check('healing stops at the starting HP', dragon.hp === dragon.maxHp);
        this.check('energy is kept between turns', dragon.energy === 3 && donkey.energy === 7);
    }

    checkWawelDragon() {
        let duel = this.startResolved('SAAEEE');
        this.check('1 S does nothing for the Dragon', duel.phase === 'resolved');

        duel = this.startResolved('SSRRRA');
        const donkey = duel.opponent.monster;
        this.check('2 S let him choose an indicator before the other dice count', duel.phase === 'choosing track' && donkey.hp === donkey.maxHp);
        duel.chooseTrack('red');
        this.check('his field adds to the one from the dice', duel.tracks.red.position === 6);
        this.check('then the other dice count', donkey.hp === donkey.maxHp - 1 && duel.phase === 'resolved');

        duel = this.startResolved('SSSSSS');
        duel.chooseTrack('blue');
        this.check('6 S still move an indicator by only 1', duel.tracks.blue.position === 7 && duel.phase === 'resolved');

        duel = this.startResolved('SSEEEE');
        duel.skipTrackChoice();
        this.check('he may also leave the indicators alone', duel.tracks.red.position === 8 && duel.tracks.blue.position === 8 && duel.phase === 'resolved');
    }

    checkDonkeyMonkey() {
        const expectedBonuses = [
            { letters: 'SSEEEE', retosses: 2, dice: 6 },
            { letters: 'SSSEEE', retosses: 3, dice: 6 },
            { letters: 'SSSSEE', retosses: 3, dice: 7 },
            { letters: 'SSSSSE', retosses: 3, dice: 8 },
            { letters: 'SSSSSS', retosses: 4, dice: 8 }
        ];
        for (const { letters, retosses, dice } of expectedBonuses) {
            const duel = this.startResolved(letters, new DonkeyMonkey(), new WawelDragon());
            this.playNextTurn(duel, 'EEEEEE');
            this.nextTurn(duel, 'EEEEEEEE');
            this.check(`${letters.lastIndexOf('S') + 1} S give Donkey Monkey ${retosses} re-tosses and ${dice} dice next turn`, duel.retossesLeft === retosses && duel.pool.all.length === dice);
        }

        this.check('the S hint names the bonus', new DonkeyMonkey().describeSpecial(4).startsWith('4 S give Donkey Monkey +1 toss, +1 white die next turn'));

        const duel = this.startResolved('SSSSSS', new DonkeyMonkey(), new WawelDragon());
        this.nextTurn(duel, 'EEEEEE');
        this.check('the bonus does not go to the opponent', duel.retossesLeft === 2 && duel.pool.all.length === 6);
        duel.finishTossing();
        this.playNextTurn(duel, 'SSSSSSSS');
        this.check('8 S count as 6', duel.activePlayer.monster.nextTurnBonus.extraTosses === 2 && duel.activePlayer.monster.nextTurnBonus.whiteDice === 2);
        this.playNextTurn(duel, 'EEEEEE');
        this.playNextTurn(duel, 'EEEEEEEE');
        this.playNextTurn(duel, 'EEEEEE');
        this.nextTurn(duel, 'EEEEEE');
        this.check('the bonus lasts for one turn', duel.retossesLeft === 2 && duel.pool.all.length === 6);
    }

    checkOtherMonsters() {
        let duel = this.startResolved('SSSSEE', new Basilisk(), new WawelDragon());
        this.nextTurn(duel, 'EEEEEE');
        this.check('4 S of Basilisk take 2 re-tosses from the opponent', duel.retossesLeft === 0);

        duel = this.startResolved('SSEEEE', new GoldenDuck(), new WawelDragon());
        const claws = new ClawsCard();
        duel.market.faceUp = [claws, new BlowCard(), new BlowCard()];
        duel.buyCard(claws);
        this.check('2 S of Golden Duck make only the first card 2 cheaper', duel.activePlayer.monster.energy === 4 - (claws.cost - 2) && duel.priceOf(claws) === claws.cost);

        duel = this.startDuel('SSSSEE', new BatCat(), new WawelDragon());
        const [batCat, dragon] = duel.players.map(player => player.monster);
        batCat.hp = 3;
        duel.finishTossing();
        this.check('4 S of Bat Cat move 2 HP from the opponent to him', batCat.hp === 5 && dragon.hp === dragon.maxHp - 2);

        duel = this.startResolved('SSSSEE', new MoleTroll(), new WawelDragon());
        duel.placeTrap('red', 9);
        duel.placeTrap('blue', 9);
        this.check('4 S of Mole Troll set 2 free traps', duel.tracks.red.traps.length === 1 && duel.tracks.blue.traps.length === 1 && duel.phase === 'resolved');
    }

    checkVictory() {
        let duel = this.startDuel('AAAEEE');
        duel.opponent.monster.hp = 3;
        duel.finishTossing();
        this.check('0 HP is a knockout', duel.winner === duel.players[0] && duel.winReason === 'knockout');
        this.check('nothing can be played after the end', this.refuses(() => duel.endTurn()));

        duel = this.startDuel('RRRAAA');
        duel.tracks.red.position = 2;
        duel.opponent.monster.hp = 1;
        duel.finishTossing();
        this.check('an indicator on the edge wins before the attack counts', duel.winReason === 'red' && duel.opponent.monster.hp === 1);

        duel = this.startResolved('SSAAAA');
        duel.tracks.blue.position = 2;
        duel.chooseTrack('blue');
        this.check('the Dragon can win with his S', duel.winReason === 'blue' && duel.phase === 'over');

        duel = this.startResolved('EEEEEE');
        duel.tracks.blue.position = 13;
        this.playNextTurn(duel, 'BBBBBB');
        this.check('the second player wins at field 15', duel.winner === duel.players[1] && duel.tracks.blue.position === 15);
    }
}
