class FightChecks {
    constructor() {
        this.results = [];
        this.unluckyRoll = () => 0.99;
        this.luckyRoll = () => 0;
    }

    check(description, passed) {
        this.results.push({ description, passed });
    }

    newFight(isNight, zombieCount, random, hunterCount) {
        const catalog = new CharacterCatalog();
        const hunters = catalog.hunters.slice(0, hunterCount || 3).map(profile => new Combatant(profile));
        return new Fight(hunters, new Combatant(catalog.vampire), isNight, zombieCount, random || this.unluckyRoll);
    }

    everyonePlays(fight, chip) {
        return Object.fromEntries(fight.activeHunters().map(hunter => [hunter.key, chip]));
    }

    priestPlays(fight, priestChip, othersChip) {
        return { ...this.everyonePlays(fight, othersChip), 'van-helsing': priestChip };
    }

    newDuel(hunterKey, zombieCount) {
        const catalog = new CharacterCatalog();
        const hunter = new Combatant(catalog.hunters.find(profile => profile.key === hunterKey));
        return new Fight([hunter], new Combatant(catalog.vampire), true, zombieCount, this.unluckyRoll);
    }

    fillPlan(plan, available) {
        return [...plan, ...available.filter(chip => !plan.includes(chip))].slice(0, 3);
    }

    playActions(fight, actions) {
        const hunterPlans = {};
        for (const hunter of fight.activeHunters()) {
            hunterPlans[hunter.key] = this.fillPlan(actions.map(action => action[0][hunter.key]), fight.availableChips(hunter));
        }
        const choices = actions.map(action => action[1]);
        const hunterKeys = fight.activeHunters().map(hunter => hunter.key);
        const vampirePlan = this.fillPlan(choices.map(choice => choice.chip), fight.availableChips(fight.vampire)).map((chip, index) =>
            choices[index] || { chip: chip, targets: hunterKeys.slice(0, fight.targetCount(chip)) });
        fight.startClash(hunterPlans, vampirePlan);
        return actions.map(() => fight.playAction()).pop();
    }

    isRejected(action) {
        try {
            action();
            return false;
        } catch (error) {
            return true;
        }
    }

    run() {
        this.checkDamage();
        this.checkChips();
        this.checkStake();
        this.checkEscapes();
        this.checkZombies();
        this.checkEndings();
        this.checkComputerVampire();
        this.checkScare();
    }

    checkScare() {
        const scare = { chip: 'scare', targets: ['zdenek'] };
        const fight = this.newFight(true, 0);
        const report = this.playActions(fight, [[this.everyonePlays(fight, 'peg'), scare]]);
        const zdenek = fight.hunters[1];
        this.check('scare drives its target out of the fight', !fight.activeHunters().includes(zdenek) && report.hunterResults[1].scared);
        this.check('the scared hunter is unhurt and deals nothing', zdenek.hp === 24 && fight.vampire.hp === 58 - 14);
        this.check('two scares per fight', fight.copiesLeft(fight.vampire, 'scare') === 1 && fight.availableChips(fight.vampire).includes('scare'));
        const duel = this.newFight(true, 0, null, 1);
        this.check('no scare against a lone hunter', !duel.availableChips(duel.vampire).includes('scare'));
        this.check('a planned scare against one hunter is refused', this.isRejected(() =>
            duel.startClash({ 'van-helsing': ['knife', 'knife', 'knife'] }, [{ chip: 'scare', targets: ['van-helsing'] }, { chip: 'claw', targets: ['van-helsing'] }, { chip: 'claw', targets: ['van-helsing'] }])));
    }

    checkDamage() {
        let fight = this.newFight(true, 0);
        this.playActions(fight, [[this.everyonePlays(fight, 'peg'), { chip: 'strength', targets: ['zdenek'] }]]);
        this.check('three pegs deal 7 each', fight.vampire.hp === 58 - 21);
        this.check('only the target is hurt', fight.hunters.map(hunter => hunter.hp).join() === '10,20,20');

        fight = this.newFight(true, 0);
        this.playActions(fight, [[this.priestPlays(fight, 'crucifix', 'peg'), { chip: 'teeth', targets: ['van-helsing'] }]]);
        this.check('the crucifix deals 6 and stops teeth and healing', fight.vampire.hp === 58 - 6 - 14 && fight.hunters[0].hp === 10);

        fight = this.newFight(true, 0);
        this.playActions(fight, [[this.everyonePlays(fight, 'knife'), { chip: 'teeth', targets: ['zdenek'] }]]);
        this.check('teeth that draw blood heal 2 HP', fight.vampire.hp === 58 - 6 + 2);
        this.check('the fight counts the bites', fight.bites.zdenek === 1 && !('van-helsing' in fight.bites));

        fight = this.newFight(true, 0, null, 1);
        this.playActions(fight, [[{ 'van-helsing': 'holy-water' }, { chip: 'claw', targets: ['van-helsing'] }]]);
        this.check('holy water deals 5', fight.vampire.hp === 58 - 5);

        fight = this.newFight(true, 0);
        const report = this.playActions(fight, [[this.everyonePlays(fight, 'peg'), { chip: 'rats', targets: ['zdenek', 'holmwood'] }]]);
        this.check('rats infect only the bitten', report.hunterResults.map(result => result.infected).join() === 'false,true,true');
    }

    checkChips() {
        const fight = this.newFight(false, 0);
        const dodge = { chip: 'vampire-dodge', targets: [] };
        const claw = { chip: 'claw', targets: ['zdenek'] };
        const strength = { chip: 'strength', targets: ['zdenek'] };
        const teeth = { chip: 'teeth', targets: ['zdenek'] };
        this.check('there is no fog by day', !fight.availableChips(fight.vampire).includes('fog'));
        this.check('two-target attacks need two targets', this.isRejected(() =>
            this.playActions(fight, [[this.everyonePlays(fight, 'peg'), { chip: 'wolves', targets: ['zdenek'] }]])));
        const samePlans = chips => Object.fromEntries(fight.hunters.map(hunter => [hunter.key, chips]));
        this.check('a plan needs three chips', this.isRejected(() => fight.startClash(samePlans(['peg', 'knife']), [dodge, claw, teeth])));
        this.check('the only peg cannot be planned twice', this.isRejected(() => fight.startClash(samePlans(['peg', 'peg', 'knife']), [dodge, claw, teeth])));
        fight.startClash(samePlans(['peg', 'knife', 'sword']), [dodge, strength, teeth]);
        const reports = [fight.playAction(), fight.playAction(), fight.playAction()];
        this.check('chips are played in the planned order', reports.map(report => report.vampireChip).join() === 'vampire-dodge,strength,teeth'
            && reports.map(report => report.hunterResults[0].chip).join() === 'peg,knife,sword');
        this.check('a second clash follows the first', fight.clashNumber === 2 && fight.actionNumber === 1 && !fight.clashIsRunning());
        const rats = { chip: 'rats', targets: ['zdenek', 'holmwood'] };
        const bats = { chip: 'bats', targets: fight.hunters.map(hunter => hunter.key) };
        this.check('a played peg is gone for the rest of the fight', this.isRejected(() =>
            fight.startClash(samePlans(['peg', 'knife', 'sword']), [claw, rats, bats])));
        this.check('played strength is gone for the rest of the fight', this.isRejected(() =>
            fight.startClash(samePlans(['hunter-escape', 'knife', 'sword']), [strength, rats, bats])));
        this.checkCopies();
        this.check('wolves can hit a lone hunter', this.newFight(true, 0, null, 1).targetCount('wolves') === 1);
    }

    checkCopies() {
        const fight = this.newFight(true, 0, null, 1);
        const hunter = fight.hunters[0];
        const copiesOf = (combatant, chips) => chips.map(chip => fight.copiesLeft(combatant, chip)).join();
        this.check('hunters start with the agreed copies', copiesOf(hunter, ['hunter-dodge', 'knife', 'sword', 'peg', 'crucifix', 'holy-water']) === '3,4,3,1,1,1');
        this.check('Van Helsing has no pike or axe', copiesOf(hunter, ['pike', 'axe']) === '0,0');
        const group = this.newFight(true, 0);
        const [, zdenek, holmwood] = group.hunters;
        const specialChips = ['pike', 'axe', 'crucifix', 'holy-water', 'silver-bullet', 'hunter-dodge'];
        const specialCopies = other => specialChips.map(chip => group.copiesLeft(other, chip)).join();
        this.check('Zdenek has pike and axe, no bullets and one dodge', specialCopies(zdenek) === '2,2,0,0,0,1');
        this.check('Lord Holmwood has two bullets, but no pike or axe', specialCopies(holmwood) === '0,0,0,0,2,3');
        this.check('Zdenek has 24 HP and Lord Holmwood 20', zdenek.hp === 24 && holmwood.hp === 20);
        this.check('a forbidden chip is not accepted', this.isRejected(() =>
            fight.startClash({ 'van-helsing': ['axe', 'knife', 'knife'] }, ['claw', 'claw', 'claw'].map(chip => ({ chip: chip, targets: ['van-helsing'] })))));
        this.check('the vampire starts with the agreed copies', copiesOf(fight.vampire, ['vampire-dodge', 'claw', 'teeth', 'strength']) === '3,4,3,1');
        const dodge = { chip: 'vampire-dodge', targets: [] };
        fight.startClash({ 'van-helsing': ['hunter-dodge', 'hunter-dodge', 'hunter-dodge'] }, [dodge, dodge, dodge]);
        fight.playAction();
        this.check('each played copy is spent', copiesOf(hunter, ['hunter-dodge']) === '2' && copiesOf(fight.vampire, ['vampire-dodge']) === '2');
        fight.playAction();
        fight.playAction();
        this.check('a fourth dodge is not allowed', this.isRejected(() =>
            fight.startClash({ 'van-helsing': ['hunter-dodge', 'knife', 'knife'] }, [{ chip: 'claw', targets: ['van-helsing'] }, { chip: 'teeth', targets: ['van-helsing'] }, { chip: 'bats', targets: ['van-helsing'] }])));
    }

    checkStake() {
        const strength = { chip: 'strength', targets: ['zdenek'] };
        let fight = this.newFight(false, 0, this.luckyRoll);
        this.playActions(fight, [[this.everyonePlays(fight, 'peg'), strength]]);
        this.check('a lucky peg kills by day', fight.outcome === 'vampire-killed' && fight.vampire.hp === 0);
        fight = this.newFight(true, 0, this.luckyRoll);
        this.playActions(fight, [[this.everyonePlays(fight, 'peg'), strength]]);
        this.check('a peg never kills at once by night', fight.vampire.isAlive());
        fight = this.newFight(false, 3, this.luckyRoll);
        fight.placeZombies(fight.hunters.map(hunter => hunter.key));
        this.playActions(fight, [[this.everyonePlays(fight, 'peg'), strength]]);
        this.check('a zombie stops the lucky peg', fight.vampire.hp === 58);
    }

    checkEscapes() {
        const vampireEscape = { chip: 'vampire-escape', targets: [] };
        let fight = this.newFight(true, 0);
        this.playActions(fight, [[this.priestPlays(fight, 'crucifix', 'knife'), vampireEscape]]);
        this.check('the crucifix does not block him at night', fight.outcome === 'vampire-escaped');
        fight = this.newFight(false, 0);
        this.playActions(fight, [[{ 'van-helsing': 'crucifix', 'zdenek': 'peg', 'holmwood': 'peg' }, vampireEscape]]);
        this.check('one crucifix blocks him by day', fight.outcome === null);
        fight = this.newFight(true, 0);
        this.playActions(fight, [
            [this.everyonePlays(fight, 'peg'), { chip: 'fog', targets: fight.hunters.map(hunter => hunter.key) }],
            [this.priestPlays(fight, 'holy-water', 'knife'), vampireEscape]
        ]);
        this.check('nothing blocks an escape right after fog', fight.outcome === 'vampire-escaped');
        fight = this.newFight(true, 1);
        fight.placeZombies(['van-helsing']);
        this.playActions(fight, [[{ 'van-helsing': 'holy-water', 'zdenek': 'peg', 'holmwood': 'peg' }, vampireEscape]]);
        this.check('a zombie keeps holy water from blocking him', fight.outcome === 'vampire-escaped');
        fight = this.newFight(true, 0);
        this.playActions(fight, [[this.everyonePlays(fight, 'hunter-escape'), { chip: 'wolves', targets: ['van-helsing', 'zdenek'] }]]);
        this.check('wolves block only the escapes of their targets', fight.activeHunters().map(hunter => hunter.key).join() === 'van-helsing,zdenek');
        fight = this.newFight(true, 0);
        const report = this.playActions(fight, [
            [{ 'van-helsing': 'peg', 'zdenek': 'hunter-escape', 'holmwood': 'peg' }, { chip: 'vampire-dodge', targets: [] }],
            [this.priestPlays(fight, 'crucifix', 'knife'), { chip: 'strength', targets: ['zdenek'] }]
        ]);
        this.check('an attack on someone who left hits another hunter', report.targets.join() === 'van-helsing' && report.hunterResults.length === 2);
    }

    strikeZombies(hunterKey, weapon, zombieCount, vampireChoice) {
        const fight = this.newDuel(hunterKey, zombieCount);
        fight.placeZombies([hunterKey]);
        this.playActions(fight, [[{ [hunterKey]: weapon }, vampireChoice]]);
        return fight;
    }

    checkZombies() {
        const dodge = { chip: 'vampire-dodge', targets: [] };
        this.check('a sword kills two zombies', this.strikeZombies('van-helsing', 'sword', 3, dodge).zombies.length === 1);
        this.check('a knife wounds a zombie', this.strikeZombies('van-helsing', 'knife', 1, dodge).zombies[0].hp === 1);
        const afterAxe = this.strikeZombies('zdenek', 'axe', 1, dodge);
        this.check('an axe kills a zombie and wounds the vampire', afterAxe.zombies.length === 0 && afterAxe.vampire.hp === 44);
        const afterPike = this.strikeZombies('zdenek', 'pike', 1, { chip: 'strength', targets: ['zdenek'] });
        this.check('a pike reaches past the zombie', afterPike.zombies.length === 1 && afterPike.vampire.hp === 42);
        this.check('a crucifix does not hurt a zombie', this.strikeZombies('van-helsing', 'crucifix', 1, dodge).zombies[0].hp === 2);
    }

    checkEndings() {
        let fight = this.newFight(true, 0);
        const firstClash = [['peg', 'claw'], ['sword', 'teeth'], ['hunter-dodge', 'strength']];
        const secondClash = [['knife', 'wolves'], ['sword', 'rats'], ['knife', 'vampire-dodge']];
        const outcomes = [];
        for (const clash of [firstClash, secondClash]) {
            const hunterPlans = Object.fromEntries(fight.hunters.map(hunter =>
                [hunter.key, clash.map(([chip]) => chip)]));
            const vampirePlan = clash.map(([, chip]) => ({ chip: chip, targets: ['holmwood', 'zdenek'].slice(0, fight.targetCount(chip)) }));
            fight.startClash(hunterPlans, vampirePlan);
            clash.forEach(() => outcomes.push(fight.playAction().outcome));
        }
        this.check('a fight ends after two clashes of three actions', outcomes.length === 6 && outcomes.indexOf('time-up') === 5);
        const strength = { chip: 'strength', targets: ['van-helsing'] };
        fight = this.newFight(true, 0, null, 1);
        fight.hunters[0].hp = 4;
        this.playActions(fight, [[{ 'van-helsing': 'peg' }, strength]]);
        this.check('a fight ends when no hunters are left', fight.outcome === 'hunters-gone' && fight.hunters[0].hp === 0);
        fight = this.newFight(true, 0, null, 1);
        fight.hunters[0].hp = 4;
        fight.vampire.hp = 4;
        this.playActions(fight, [[{ 'van-helsing': 'peg' }, strength]]);
        this.check('if both fall, the vampire is dead', fight.outcome === 'vampire-killed');
    }

    shuffle(chips) {
        return chips.map(chip => ({ chip, order: Math.random() })).sort((first, second) => first.order - second.order).map(entry => entry.chip);
    }

    playRandomFight(isNight, zombieCount, hunterCount) {
        const fight = this.newFight(isNight, zombieCount, Math.random, hunterCount);
        const vampireMind = new VampireMind(fight, Math.random);
        while (!fight.outcome) {
            vampireMind.placeZombies();
            const hunterPlans = {};
            for (const hunter of fight.activeHunters()) {
                const pile = fight.availableChips(hunter).flatMap(chip => Array(fight.copiesLeft(hunter, chip)).fill(chip));
                hunterPlans[hunter.key] = this.shuffle(pile).slice(0, 3);
            }
            fight.startClash(hunterPlans, vampireMind.planClash());
            while (fight.clashIsRunning()) {
                fight.playAction();
            }
        }
    }

    checkComputerVampire() {
        this.check('the computer vampire only makes legal moves', !this.isRejected(() => {
            for (let attempt = 0; attempt < 24; attempt += 1) {
                this.playRandomFight(attempt % 2 === 0, attempt % 4, 1 + attempt % 3);
            }
        }));
        this.check('computer hunters only make legal plans', !this.isRejected(() => {
            for (let attempt = 0; attempt < 12; attempt += 1) {
                this.playComputerFight(attempt % 2 === 0, attempt % 4, 1 + attempt % 3);
            }
        }));
    }

    playComputerFight(isNight, zombieCount, hunterCount) {
        const fight = this.newFight(isNight, zombieCount, Math.random, hunterCount);
        const vampireMind = new VampireMind(fight, Math.random);
        const hunterMind = new HunterMind(fight, Math.random);
        while (!fight.outcome) {
            vampireMind.placeZombies();
            fight.startClash(hunterMind.planHunters(), vampireMind.planClash());
            while (fight.clashIsRunning()) {
                fight.playAction();
            }
        }
    }

    summary() {
        const failures = this.results.filter(result => !result.passed);
        const header = `Rule checks passed: ${this.results.length - failures.length} of ${this.results.length}`;
        return [header, ...failures.map(failure => `FAILED: ${failure.description}`)].join('\n');
    }
}

const fightChecks = new FightChecks();
fightChecks.run();
const ruleChecks = document.getElementById('rule-checks');
ruleChecks.textContent = fightChecks.summary();
ruleChecks.classList.toggle('failed', fightChecks.results.some(result => !result.passed));
