class ConspiracyRuleChecks extends BattleRuleChecks {
    run() {
        this.checkSuspicion();
        this.checkReunion();
        this.checkSupplies();
        this.checkProtection();
        this.checkYourDeath();
        this.checkUniforms();
        this.checkBriefingActs();
        this.checkSewerActs();
        this.checkHoldingBack();
        this.checkDuel();
        return this.results;
    }

    conspire(caseDetails = { hasRunOut: true }) {
        const dice = new QueuedDice();
        const caseFile = Object.assign(new CaseFile(), caseDetails);
        caseFile.condemn('andrzej');
        const conspiracy = new Conspiracy(new GuardCatalog().createSquad(), dice, 'jerzy', caseFile);
        const levels = () => conspiracy.colleagues().map(guard => conspiracy.suspicion.levelOf(guard)).join();
        return { dice, conspiracy, levels, guard: key => conspiracy.guards.find(guard => guard.key === key) };
    }

    checkSuspicion() {
        this.check('suspicion starts at 2', this.conspire().levels() === '2,2,2');
        this.check('and at 3 if the squad stayed inside in Part I', this.conspire({ hasRunOut: false }).levels() === '3,3,3');
        const { conspiracy, guard } = this.conspire();
        const { suspicion } = conspiracy;
        const change = suspicion.change(guard('olaf'), 1);
        this.check('at 3 a guard starts to wonder', change.mood === 'wonders' && change.hasNewMood);
        suspicion.change(guard('olaf'), 99);
        suspicion.change(guard('elandor'), -99);
        this.check('suspicion stays between 0 and 10', suspicion.levelOf(guard('olaf')) === 10 && suspicion.levelOf(guard('elandor')) === 0);
    }

    checkReunion() {
        const { dice, conspiracy } = this.conspire();
        dice.load([1, 5]);
        this.check('an arrested kobold is back after 1-5 days', conspiracy.rollReunion() === '5 days later');
        dice.load([2, 1]);
        this.check('or after 1-3 weeks', conspiracy.rollReunion() === '1 week later');
    }

    checkSupplies() {
        const { conspiracy } = this.conspire();
        const { traitor } = conspiracy;
        this.check('the player\'s guard has 7 healing potions and 3 protection scrolls', traitor.supplyOf('healingPotion') === 7 && traitor.supplyOf('protectionScroll') === 3);
        this.check('the colleagues have 1 potion and no such scroll',
            conspiracy.colleagues().every(guard => guard.supplyOf('healingPotion') === 1 && guard.supplyOf('protectionScroll') === 0));
    }

    checkProtection() {
        const { dice, conspiracy } = this.conspire();
        const { traitor } = conspiracy;
        const battle = new Battle([traitor], new Bestiary().createGroup('giantRat', 1), dice);
        const [rat] = battle.monsters;
        dice.load([20, 1]);
        battle.start();
        const scroll = battle.availableAbilities().find(ability => ability.key === 'protectionScroll');
        this.check('the scroll works only on its reader', scroll.targets.length === 1 && scroll.targets[0] === traitor);
        battle.useAbility('protectionScroll', traitor);
        this.check('and takes a turn', battle.currentFighter() === rat && traitor.supplyOf('protectionScroll') === 2);
        for (let round = 0; round < 3; round++) {
            dice.load([20]);
            battle.playMonsterTurn();
            if (round === 0) this.check('no second scroll while it works', !battle.availableAbilities().some(ability => ability.key === 'protectionScroll'));
            if (round < 2) battle.defend();
        }
        this.check('nothing hurts him for 3 rounds, not even a natural 20', traitor.hp === traitor.maxHp);
        battle.defend();
        this.check('then it is over', !traitor.isInvincible());
        dice.load([20, 20, 1, 1]);
        battle.playMonsterTurn();
        this.check('and he can be hurt again', traitor.hp < traitor.maxHp);
    }

    checkYourDeath() {
        const { dice, conspiracy } = this.conspire();
        const battle = new Battle(conspiracy.guards, new Bestiary().createGroup('giantRat', 2), dice);
        battle.playersGuard = conspiracy.traitor;
        battle.wound(conspiracy.guards.find(guard => guard !== conspiracy.traitor), 99);
        this.check('the fight goes on when a colleague dies', battle.outcome === null);
        battle.wound(conspiracy.traitor, 99);
        this.check('it is lost when the player\'s guard dies', battle.outcome === 'defeat');
        this.check('and the game ends', conspiracy.endingAfterDeath() === 'yourDeath');
        conspiracy.colleagues().forEach(guard => guard.takeDamage(99));
        this.check('with another ending if nobody is left', conspiracy.endingAfterDeath() === 'sewersKeep');
    }

    checkUniforms() {
        const { dice, conspiracy, levels, guard } = this.conspire();
        dice.load([4, 4, 1, 2]);
        const { rolls, stained } = conspiracy.rollUniforms();
        this.check('the traitor rolls first', rolls[0].guard === conspiracy.traitor);
        this.check('the same roll means a stain and less suspicion', stained.length === 1 && stained[0] === guard('olaf') && levels() === '1,2,2');
    }

    checkBriefingActs() {
        let plot = this.conspire();
        plot.conspiracy.dressTraitor('Unbuttoned');
        this.check('the missing button can be seen', plot.conspiracy.traitor.look.endsWith('Unbuttoned'));
        plot.conspiracy.sewButton();
        this.check('and so can the new one', plot.conspiracy.traitor.look.endsWith('Resewn'));
        this.check('a new button fools everyone but the sharpest guard', plot.levels() === '1,3,1');
        plot = this.conspire();
        plot.dice.load([7]);
        plot.conspiracy.stealButton(plot.guard('olaf'));
        this.check('14 steals a button unseen', plot.conspiracy.robbedGuard === plot.guard('olaf') && plot.levels() === '2,2,2');
        plot = this.conspire();
        plot.dice.load([6]);
        plot.conspiracy.stealButton(plot.guard('olaf'));
        this.check('13 is seen by everyone', plot.conspiracy.robbedGuard === null && plot.levels() === '4,4,4');
        plot = this.conspire();
        plot.dice.load([9]);
        plot.conspiracy.laughOff();
        this.check('a good joke calms everyone', plot.levels() === '1,1,1');
        plot.dice.load([8]);
        plot.conspiracy.laughOff();
        this.check('a bad one does not', plot.levels() === '2,2,2');
    }

    checkSewerActs() {
        const { dice, conspiracy, levels, guard } = this.conspire();
        dice.load([1]);
        conspiracy.hideTrace();
        this.check('the sharpest guard sees a failed Sleight of Hand', levels() === '2,4,2');
        dice.load([10]);
        conspiracy.blame(guard('teksasu'));
        this.check('blaming somebody calms the listener', levels() === '2,4,1');
        this.check('going ahead needs 2 traces', !conspiracy.canGoAhead(1) && conspiracy.canGoAhead(2));
        dice.load([1]);
        conspiracy.goAhead();
        this.check('a failure alarms everyone, and there is no second try', levels() === '4,6,3' && !conspiracy.canGoAhead(3));
        dice.load([10]);
        this.check('13 persuades a friendly kobold', conspiracy.persuadeFugitive().check.isSuccess && levels() === '4,6,3');
        conspiracy.traitor.takeDamage(99);
        this.check('a dead traitor plots no more', !conspiracy.isActive());
    }

    checkHoldingBack() {
        const { dice, conspiracy, levels } = this.conspire();
        const battle = new Battle(conspiracy.guards, new Bestiary().createGroup('giantRat', 1), dice);
        const { traitor, guards } = conspiracy;
        const [rat] = battle.monsters;
        battle.traitor = traitor;
        guards.forEach(guard => {
            guard.row = 1;
        });
        dice.load([1, 1, 1, 20, 2]);
        battle.start();
        this.check('only the traitor can hold back', battle.currentFighter() === traitor && battle.canHoldBack());
        battle.holdBack();
        this.check('monsters go for the others', !battle.targetsFor(rat, rat.weapons[0]).includes(traitor));
        dice.load([20, 1, 1]);
        battle.strike(rat, rat.weapons[0], guards[0]);
        dice.load([20, 1, 1]);
        battle.strike(rat, rat.weapons[0], guards[0]);
        conspiracy.noticeHoldingBack(battle.witnesses);
        this.check('a guard hurt meanwhile notices it once', levels() === '3,2,2');
    }

    checkDuel() {
        const { dice, conspiracy } = this.conspire();
        const { traitor, fugitive } = conspiracy;
        const battle = new Battle([traitor], [new Bestiary().createFugitive(fugitive)], dice);
        const [kobold] = battle.monsters;
        battle.surprise(kobold);
        dice.load([1, 20]);
        battle.start();
        this.check('the traitor acts first in the duel', battle.currentFighter() === traitor && kobold.name === 'Maciek');
        this.check('and Jerzy can use Sneak Attack', battle.canSneakAttack(traitor, kobold));
        battle.defend();
        const events = battle.playMonsterTurn();
        this.check('the surprised kobold loses his first turn', !events.some(event => event.type === 'attack'));
        battle.defend();
        this.check('then he attacks twice', battle.playMonsterTurn().filter(event => event.type === 'attack').length === 2);
        dice.load([3]);
        this.check('10 takes the button from his pocket', conspiracy.takeButton().isSuccess && conspiracy.hasTakenButton);
    }
}
