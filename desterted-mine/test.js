class QueuedDice extends Dice {
    constructor() {
        super();
        this.queue = [];
        this.defaultRoll = 10;
    }

    load(rolls) {
        this.queue = [...rolls];
    }

    roll(sides) {
        return Math.min(sides, this.queue.shift() ?? this.defaultRoll);
    }
}

class BattleRuleChecks {
    constructor() {
        this.results = [];
    }

    check(description, passed) {
        this.results.push({ description, passed });
    }

    startBattle(mercenaryKeys, skeletonCount, openerKey) {
        const heroes = new HeroCatalog().createParty(mercenaryKeys);
        const skeletons = new Bestiary().createGroup('skeleton', skeletonCount);
        const dice = new QueuedDice();
        const opener = [...heroes, ...skeletons].find(fighter => fighter.key === openerKey);
        dice.load([...heroes, ...skeletons].map(fighter => fighter === opener ? 20 : 1));
        const battle = new Battle(heroes, skeletons, dice);
        battle.start();
        return battle;
    }

    find(battle, key) {
        return battle.heroes.find(hero => hero.key === key);
    }

    attackWith(battle, weaponIndex, rolls, target = battle.monsters[0]) {
        battle.dice.load(rolls);
        return battle.attack(battle.currentFighter().weapons[weaponIndex], target);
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
        this.checkInitiative();
        this.checkAttackRolls();
        this.checkMultipleAttacks();
        this.checkRows();
        this.checkDefending();
        this.checkHealing();
        this.checkSpecialAttacks();
        this.checkDwarves();
        this.checkOutcomes();
        return this.results;
    }

    checkInitiative() {
        const battle = this.startBattle(['zawisza', 'kuba'], 2, 'zawisza');
        this.check('the highest initiative total acts first', battle.currentFighter().key === 'zawisza');
        this.check('the rest follow by total', battle.order[1].key === 'kuba');
        this.check('a skeleton adds its DEX bonus twice', battle.monsters[0].initiative === 4);
    }

    checkAttackRolls() {
        let battle = this.startBattle(['zawisza'], 2, 'zawisza');
        let [event] = this.attackWith(battle, 0, [6, 3]);
        this.check('a total equal to Armor Class hits', event.isHit && event.total === 13 && event.damage === 7);
        this.check('any hit destroys a skeleton', !battle.monsters[0].isAlive());

        battle = this.startBattle(['zawisza'], 2, 'zawisza');
        [event] = this.attackWith(battle, 0, [5]);
        this.check('a total below Armor Class misses', !event.isHit && battle.monsters[0].isAlive());

        battle = this.startBattle(['zawisza'], 2, 'zawisza');
        battle.monsters[0].baseArmorClass = 2;
        [event] = this.attackWith(battle, 0, [1]);
        this.check('a natural 1 always misses', !event.isHit);

        battle = this.startBattle(['zawisza'], 2, 'zawisza');
        battle.monsters[0].baseArmorClass = 99;
        [event] = this.attackWith(battle, 0, [20, 3, 4]);
        this.check('a natural 20 always hits and doubles the dice', event.isCritical && event.damage === 11);
    }

    checkMultipleAttacks() {
        const battle = this.startBattle(['zawisza'], 3, 'zawisza');
        this.attackWith(battle, 0, [10, 1]);
        this.check('Zawisza keeps his turn for a second attack', battle.currentFighter().key === 'zawisza');
        this.check('he cannot defend between attacks', !battle.canDefend());
        this.check('he cannot change weapon between attacks', battle.availableWeapons().length === 1);
        this.attackWith(battle, 0, [10, 1], battle.monsters[1]);
        this.check('the second attack can hit another target', !battle.monsters[1].isAlive());
        this.check('his turn ends after two attacks', battle.currentFighter().key !== 'zawisza');
    }

    checkRows() {
        let battle = this.startBattle(['zawisza', 'kuba'], 2, 'kuba');
        const names = () => battle.availableWeapons().map(weapon => weapon.name).join();
        this.check('the 2nd row can only shoot', names() === 'Shortbow');
        this.check('a melee attack from the 2nd row is rejected',
            this.isRejected(() => battle.attack(battle.currentFighter().weapons[1], battle.monsters[0])));
        this.find(battle, 'zawisza').takeDamage(99);
        this.check('the 2nd row fights in melee when the 1st is empty', names() === 'Shortbow,Dagger');

        battle = this.startBattle(['zawisza', 'kuba'], 2, 'skeleton');
        const skeleton = battle.monsters[0];
        const reachable = () => battle.targetsFor(skeleton, skeleton.weapons[0]).map(hero => hero.key).join();
        this.check('a skeleton reaches only the 1st row', reachable() === 'zawisza');
        this.find(battle, 'zawisza').takeDamage(99);
        this.check('then only the 2nd row', reachable() === 'kuba');
        this.find(battle, 'kuba').takeDamage(99);
        this.check('and the dwarves last', reachable() === 'durgin,tolek');

        const catalog = new HeroCatalog();
        const lump = catalog.create('lump');
        const durgin = catalog.create('durgin');
        lump.switchRow();
        durgin.switchRow();
        this.check('a mercenary can change row, a dwarf cannot', lump.row === 2 && durgin.row === 3);
    }

    checkDefending() {
        const battle = this.startBattle(['zawisza'], 2, 'zawisza');
        const zawisza = this.find(battle, 'zawisza');
        const skeleton = battle.monsters[0];
        battle.defend();
        battle.dice.load([18, 3]);
        const event = battle.strike(skeleton, skeleton.weapons[0], zawisza);
        this.check('attacks on a defender use the lower of two dice', event.rolls.length === 2 && event.natural === 3);
        battle.turnIndex = 0;
        battle.openTurn();
        this.check('defending ends on the next turn', !zawisza.isDefending);
    }

    checkHealing() {
        let battle = this.startBattle(['zawisza', 'palladyn'], 2, 'palladyn');
        let zawisza = this.find(battle, 'zawisza');
        const palladyn = this.find(battle, 'palladyn');
        zawisza.hp = 10;
        battle.dice.load([3]);
        battle.useAbility('holyWater', zawisza);
        this.check('holy water heals 1d4+2', zawisza.hp === 15);
        this.check('holy water is used up', palladyn.supplyOf('holyWater') === 4);

        battle = this.startBattle(['zawisza', 'palladyn'], 2, 'zawisza');
        zawisza = this.find(battle, 'zawisza');
        const offers = key => battle.availableAbilities().some(option => option.key === key);
        zawisza.hp = 12;
        this.check('Durgin refuses a potion above 25% HP', !offers('healingPotion'));
        zawisza.hp = 11;
        this.check('Durgin hands over a potion at 25% HP', offers('healingPotion'));
        battle.dice.load([2]);
        battle.useAbility('healingPotion', zawisza);
        this.check('a potion heals 1d4+4 and comes from Durgin',
            zawisza.hp === 17 && this.find(battle, 'durgin').supplyOf('healingPotion') === 5);

        battle = this.startBattle(['zawisza', 'palladyn'], 2, 'palladyn');
        this.find(battle, 'zawisza').takeDamage(99);
        this.check('the dead cannot be healed', battle.availableAbilities().length === 0);

        battle = this.startBattle(['zawisza'], 2, 'zawisza');
        zawisza = this.find(battle, 'zawisza');
        zawisza.hp = 40;
        battle.dice.load([10]);
        battle.useAbility('secondWind', zawisza);
        this.check('healing stops at maximum HP', zawisza.hp === 44);
    }

    checkSpecialAttacks() {
        let battle = this.startBattle(['zawisza', 'kuba'], 2, 'kuba');
        const kuba = this.find(battle, 'kuba');
        let [event] = this.attackWith(battle, 0, [2, 12, 1]);
        this.check('Ambush gives advantage and 5 damage in round 1',
            event.rolls.length === 2 && event.natural === 12 && event.damage === 10);
        battle.round = 2;
        this.check('Ambush stops after round 1', !battle.isAmbush(kuba, battle.monsters[1]));

        battle = this.startBattle(['kuba'], 2, 'kuba');
        const hiddenKuba = this.find(battle, 'kuba');
        battle.useAbility('invisibility', hiddenKuba);
        const skeleton = battle.monsters[0];
        this.check('an invisible hero cannot be targeted',
            !battle.targetsFor(skeleton, skeleton.weapons[0]).includes(hiddenKuba));
        battle.round = 2;
        battle.dice.load([2, 15, 1]);
        event = battle.strike(hiddenKuba, hiddenKuba.weapons[0], skeleton);
        this.check('attacking from invisibility has advantage and reveals him',
            event.natural === 15 && !hiddenKuba.isInvisible);

        battle = this.startBattle(['palladyn'], 2, 'palladyn');
        [event] = this.attackWith(battle, 1, [7, 2, 2]);
        this.check('Sacred Flame burns on a failed save', event.isHit && event.total === 9 && event.damage === 4);
        battle = this.startBattle(['palladyn'], 2, 'palladyn');
        [event] = this.attackWith(battle, 1, [8]);
        this.check('Sacred Flame does nothing on a successful save', !event.isHit && event.damage === 0);

        battle = this.startBattle(['lump'], 2, 'lump');
        const lump = this.find(battle, 'lump');
        const toughSkeleton = battle.monsters[0];
        toughSkeleton.hp = 30;
        battle.useAbility('ratPoison', lump);
        battle.dice.load([15, 1]);
        battle.strike(lump, lump.weapons[0], toughSkeleton);
        battle.dice.load([4]);
        battle.sufferPoison(toughSkeleton);
        this.check('rat poison keeps hurting after the hit',
            toughSkeleton.hp === 20 && toughSkeleton.poisonTurnsLeft === 2 && !lump.hasPoisonedWeapon);

        battle = this.startBattle(['zawisza', 'goblin-g'], 2, 'goblin-g');
        [event] = this.attackWith(battle, 0, [12, 2, 5]);
        this.check('Sneak Attack adds 1d6 behind a 1st row ally', event.damage === 10);
        battle = this.startBattle(['goblin-g'], 2, 'goblin-g');
        [event] = this.attackWith(battle, 0, [12, 2]);
        this.check('Sneak Attack needs an ally in the 1st row', event.damage === 5);
    }

    checkDwarves() {
        const battle = this.startBattle(['zawisza'], 2, 'tolek');
        const [event] = this.attackWith(battle, 0, [19, 1]);
        this.check('a hit always deals at least 1 damage', event.isHit && event.damage === 1);
        const durgin = this.find(battle, 'durgin');
        const armorWithBow = durgin.armorClass();
        durgin.wieldedWeapon = durgin.weapons[1];
        this.check('Durgin has AC 16 with the bow and 18 with the pickaxe', armorWithBow === 16 && durgin.armorClass() === 18);
    }

    checkOutcomes() {
        let battle = this.startBattle(['zawisza'], 1, 'zawisza');
        let events = this.attackWith(battle, 0, [15, 1]);
        this.check('destroying the last monster wins', events[events.length - 1].outcome === 'victory');

        battle = this.startBattle(['kuba'], 1, 'skeleton');
        this.find(battle, 'kuba').hp = 1;
        battle.dice.load([1, 19, 3]);
        events = battle.playMonsterTurn();
        this.check('losing all mercenaries loses, even with both dwarves alive',
            events[events.length - 1].outcome === 'defeat' && this.find(battle, 'durgin').isAlive());
    }
}
