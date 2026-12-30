class ScrollRuleChecks extends TrickRuleChecks {
    run() {
        this.checkMagicShield();
        this.checkWeaken();
        this.checkDurations();
        this.checkWeakenedTroll();
        this.checkMagicList();
        this.checkFeast();
        this.checkSuddenFire();
        this.checkSlow();
        this.checkParalyze();
        this.checkHonorableFights();
        this.checkRatsInDeepShaft();
        return this.results;
    }

    checkMagicShield() {
        const battle = this.startFightWith(['zawisza', 'palladyn'], [['imp', 2]], 'palladyn');
        const zawisza = this.find(battle, 'zawisza');
        const palladyn = this.find(battle, 'palladyn');
        this.check('(P)Alladyn has 3 magic shields, 2 weakens, 4 slows and 2 paralyzes',
            ['magicShield', 'weaken', 'slow', 'paralyze'].map(key => palladyn.supplyOf(key)).join() === '3,2,4,2');
        battle.useAbility('magicShield', zawisza);
        this.check('a magic shield adds 2 AC', zawisza.armorClass() === 20 && palladyn.supplyOf('magicShield') === 2);
        const shieldTargets = battle.abilityBook.availableFor(palladyn).find(option => option.key === 'magicShield').targets;
        this.check('no one can have two of them', !shieldTargets.includes(zawisza));
        zawisza.leaveBattle();
        this.check('it never outlasts the fight', zawisza.armorClass() === 18);
    }

    checkWeaken() {
        const battle = this.startFightWith(['zawisza', 'palladyn'], [['ogre', 1]], 'palladyn');
        const [ogre] = battle.monsters;
        battle.useAbility('weaken', ogre);
        battle.dice.load([19, 4, 4]);
        const event = battle.strike(ogre, ogre.weapons[0], this.find(battle, 'zawisza'));
        this.check('a weakened enemy deals 25% less damage, rounded down', event.damage === 9);

        const fireOf = key => {
            const [monster] = new Bestiary().createGroup(key, 1);
            const heroes = new HeroCatalog().createParty(['zawisza']);
            const fight = new Battle(heroes, [monster], new QueuedDice());
            monster.damageShare = 0.75;
            fight.dice.load([4, 4, 4, 4, 4, 4, 1]);
            return fight.breathe(monster)[0].hits[0].damage;
        };
        this.check('but the dragon\'s fire keeps full damage', fireOf('baron') === 24);
        this.check('unlike the chimera\'s', fireOf('chimera') === 15);
    }

    checkDurations() {
        const battle = this.startFightWith(['zawisza', 'palladyn'], [['ogre', 1]], 'palladyn');
        const zawisza = this.find(battle, 'zawisza');
        const palladyn = this.find(battle, 'palladyn');
        const [ogre] = battle.monsters;
        const book = battle.abilityBook;
        const durationsFor = (intelligence, roll) => {
            battle.dice.load([roll, roll]);
            return [book.shieldRounds, book.weakenRounds].map(rounds => book.rollDuration(rounds, { intelligence })).join();
        };
        this.check('a dull reader\'s shield lasts 2 rounds and weakness 3', durationsFor(9, 1) === '2,3');
        this.check('intelligence 10 adds a round, 14 adds two',
            durationsFor(palladyn.intelligence, 1) === '3,4' && durationsFor(14, 1) === '4,5');
        this.check('luck adds one more', durationsFor(14, 2) === '5,6');

        battle.dice.load([1, 1]);
        book.castShield(palladyn, zawisza);
        book.castWeaken(palladyn, ogre);
        const passRounds = count => {
            for (let round = 0; round < count; round++) battle.fadeSpellsOf(palladyn);
        };
        passRounds(2);
        this.check('a shield still holds in its last round', zawisza.shieldBonus === 2);
        passRounds(1);
        this.check('then it fades, weakness lasts longer', zawisza.shieldBonus === 0 && ogre.isWeakened());
        const [fade] = battle.fadeSpellsOf(palladyn);
        this.check('and fades too', fade.key === 'weaken' && !ogre.isWeakened());
    }

    checkWeakenedTroll() {
        const battle = this.startFight(['palladyn'], 'troll');
        const [troll] = battle.monsters;
        troll.hp = 50;
        battle.abilityBook.castWeaken(this.find(battle, 'palladyn'), troll);
        battle.openTurn();
        this.check('a weakened troll does not regenerate', troll.hp === 50);
        troll.clearSpells();
        battle.openTurn();
        this.check('once the weakness ends it does again', troll.hp === 60);
    }

    checkMagicList() {
        const catalog = new HeroCatalog();
        const magicOf = key => new AbilityBook({}).describeMagicOf(catalog.create(key));
        this.check('the tavern lists (P)Alladyn\'s scrolls',
            magicOf('palladyn') === 'Magic shield 3, Weaken 2, Slow 4, Paralyze 2');
        this.check('Kuba\'s and Lovelas\'s magic too',
            magicOf('kuba') === 'Scroll of invisibility 3' && magicOf('lovelas') === 'Produce Flame');
        this.check('and nothing for Zawisza', magicOf('zawisza') === '');
    }

    checkFeast() {
        const expedition = this.expeditionIn('oldGallery', ['zawisza', 'goblin-g']);
        const goblin = this.heroOf(expedition, 'goblin-g');
        this.check('the goblin has 19 HP and does not feast unhurt', goblin.maxHp === 19 && expedition.hungryFeaster() === null);
        const monsters = [['kobold', 2], ['skeleton', 3], ['imp', 1]]
            .flatMap(([key, count]) => new Bestiary().createGroup(key, count));
        const battle = new Battle(expedition.livingHeroes(), monsters, expedition.dice);
        monsters.slice(0, 5).forEach(monster => monster.takeDamage(99));
        this.check('skeletons and the living are not food', expedition.edibleAmong(battle.fallen()).length === 2);
        monsters[5].takeDamage(99);
        this.heroOf(expedition, 'tolek').hp = 0;
        const corpses = expedition.edibleAmong(battle.fallen());
        this.check('a fallen companion counts too', corpses.length === 4);
        goblin.hp = 5;
        expedition.dice.load([3]);
        this.check('a feast gives 1d4 and 1 HP for each corpse',
            expedition.hungryFeaster() === goblin && expedition.feast(goblin, corpses).amount === 7 && goblin.hp === 12);
        goblin.hp = 17;
        this.check('but never more than the maximum', expedition.feast(goblin, corpses).amount === 2 && goblin.hp === 19);
        this.check('everyone else alive watches',
            expedition.witnessesOf(goblin).map(hero => hero.key).join() === 'zawisza,durgin');
    }

    checkSuddenFire() {
        const team = ['zawisza', 'palladyn', 'dwarf-sg', 'lovelas'];
        const expedition = this.expeditionIn('oldGallery', team);
        this.check('the dragon surprises Koshalek\'s team if it skips the mine', expedition.isBurntOnEntry());
        this.check('but no other team',
            !this.expeditionIn('oldGallery', ['zawisza', 'palladyn', 'kuba', 'lovelas']).isBurntOnEntry());
        const traitors = expedition.betray();
        const [dragon] = new Bestiary().createGroup('baron', 1);
        const battle = new DragonBattle(expedition.livingHeroes(), dragon, traitors, expedition.dice, false);
        battle.dice.load([1, 1, 1, 1, 1, 2, 2, 2, 2, 4, 4, 4]);
        const [fire] = battle.breatheSuddenly();
        this.check('everyone takes his own 3d6', fire.hits.map(hit => hit.damage).join() === '3,4,6,12');
        this.check('the dwarves behind them are not burnt', traitors.every(traitor => traitor.hp === traitor.maxHp));
        const palladyn = this.find(battle, 'palladyn');
        this.check('(P)Alladyn loses his scrolls but not his holy water',
            battle.abilityBook.describeMagicOf(palladyn) === '' && palladyn.supplyOf('holyWater') === 5);

        const cleared = this.expeditionIn('oldGallery', team);
        this.clearBranch(cleared);
        this.check('a team that cleared a tunnel is safe', !cleared.isBurntOnEntry());
    }

    checkSlow() {
        let battle = this.startFightWith(['zawisza', 'palladyn'], [['imp', 3]], 'palladyn');
        const next = battle.order.find(fighter => battle.monsters.includes(fighter));
        battle.useAbility('slow', next);
        this.check('a slowed enemy acts last', battle.order[battle.order.length - 1] === next);

        battle = this.startFightWith(['zawisza', 'palladyn'], [['imp', 3]], 'palladyn');
        const hasty = battle.monsters[0];
        battle.order = [hasty, ...battle.order.filter(fighter => fighter !== hasty)];
        battle.turnIndex = 1;
        battle.slowDown(hasty);
        this.check('if it has already acted, it does not act twice in this round', battle.order[0] === hasty);
        battle.turnIndex = battle.order.length - 1;
        battle.advance();
        this.check('but it acts last from the next round on', battle.order[battle.order.length - 1] === hasty && battle.round === 2);
    }

    checkParalyze() {
        const battle = this.startFightWith(['zawisza', 'palladyn'], [['ogre', 1], ['imp', 1]], 'palladyn');
        const [ogre, imp] = battle.monsters;
        this.check('bosses cannot be paralyzed', this.namesOf(this.abilityOf(battle, 'paralyze').targets) === 'Imp' && ogre.isBoss);
        battle.abilityBook.use('paralyze', this.find(battle, 'palladyn'), imp);
        const losesTurn = () => {
            battle.turnIndex = battle.order.indexOf(imp);
            return battle.openTurn()[0].text === 'is paralyzed';
        };
        this.check('a paralyzed enemy loses 2 turns', losesTurn() && losesTurn() && !losesTurn());
    }

    checkHonorableFights() {
        const expedition = this.expeditionIn('oldGallery');
        const zawisza = this.heroOf(expedition, 'zawisza');
        expedition.endBattle(true);
        expedition.endBattle(false);
        this.check('two won fights bring Zawisza nothing yet', expedition.endBattle(true) === null && zawisza.strength === 18);
        this.check('the third one gives +3 strength', expedition.endBattle(true) === zawisza && zawisza.strength === 21);
        this.check('strength 21 means +1 to hit and damage',
            zawisza.weapons.map(weapon => `${weapon.attackBonus} ${weapon.damage}`).join() === '8 1d8+5,8 1d6+5');
        for (let fight = 0; fight < 3; fight++) expedition.endBattle(true);
        this.check('strength 24 means +3 in all', zawisza.weapons[0].attackBonus === 10 && zawisza.weapons[0].damage === '1d8+7');
        zawisza.hp = 0;
        this.check('a dead Zawisza wins nothing', expedition.endBattle(true) === null && zawisza.honorableWins === 6);
    }

    checkRatsInDeepShaft() {
        const ratsPerChamber = (branchKey, count) => {
            const expedition = this.expeditionIn(branchKey);
            return Array.from({ length: count }, () => this.enterChamber(expedition, [2, 10, 1])
                .monsters.filter(monster => monster.key === 'rats').length).join();
        };
        this.check('rats wait in every 2nd chamber of the Deep shaft', ratsPerChamber('deepShaft', 4) === '0,1,0,1');
        this.check('but not in the Old gallery', ratsPerChamber('oldGallery', 3) === '0,0,0');
        const expedition = this.expeditionIn('deepShaft');
        this.enterQuietChamber(expedition);
        const mixed = this.enterChamber(expedition, [1, 2, 2]);
        this.check('they join the monsters rolled there',
            mixed.monsters.map(monster => monster.key).join() === 'flameskull,flameskull,rats,rats');
    }
}
