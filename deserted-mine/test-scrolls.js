class ScrollRuleChecks extends TrickRuleChecks {
    run() {
        this.checkMagicShield();
        this.checkWeaken();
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
        this.check('it lasts until the fight ends', zawisza.armorClass() === 18);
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
