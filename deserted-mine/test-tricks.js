class TrickRuleChecks extends StoryRuleChecks {
    run() {
        this.checkBombOwners();
        this.checkBombSides();
        this.checkBombDamage();
        this.checkBombsAgainstTheDragon();
        this.checkAssassinate();
        this.checkAssassinateTargets();
        this.checkHangingStalactites();
        this.checkStalactiteShot();
        this.checkBlockedMonsters();
        this.checkBlockedHeroes();
        this.checkRisenOgreWhirlwind();
        return this.results;
    }

    startFightWith(mercenaryKeys, groups, openerKey) {
        const heroes = new HeroCatalog().createParty(mercenaryKeys);
        const monsters = groups.flatMap(([key, count]) => new Bestiary().createGroup(key, count));
        const dice = new QueuedDice();
        dice.load([...heroes, ...monsters].map(fighter => fighter.key === openerKey ? 20 : 1));
        const battle = new Battle(heroes, monsters, dice);
        battle.start();
        return battle;
    }

    abilityOf(battle, key) {
        return battle.availableAbilities().find(option => option.key === key);
    }

    namesOf(fighters) {
        return fighters.map(fighter => fighter.name.split(' ').pop()).join();
    }

    checkBlockedMonsters() {
        const battle = this.startFightWith(['zawisza', 'palladyn', 'lump'], [['imp', 7]], 'zawisza');
        const imps = battle.monsters;
        const reachOf = imp => battle.targetsFor(imp, imp.weapons[0]).map(hero => hero.key).join();
        this.check('a monster in the front column reaches the whole 1st row', reachOf(imps[0]) === 'zawisza,palladyn,lump');
        this.check('with friends above and below in front it cannot attack', reachOf(imps[1]) === '' && reachOf(imps[3]) === '');
        imps[6].takeDamage(99);
        this.check('a gap below lets it reach only the hero below', reachOf(imps[5]) === 'lump');
        imps[0].takeDamage(99);
        this.check('a gap above lets it reach only the hero above', reachOf(imps[1]) === 'zawisza');
        battle.turnIndex = battle.order.indexOf(imps[3]);
        const [idle] = battle.playMonsterTurn();
        this.check('a blocked monster passes its turn', idle.type === 'status' && idle.text.includes('stuck'));
    }

    checkBlockedHeroes() {
        const battle = this.startFightWith(['zawisza', 'palladyn', 'lump', 'dwarf-sg'], [['imp', 7]], 'lump');
        const names = () => battle.availableWeapons().map(weapon => weapon.name).join();
        this.check('a hero stuck behind two others can only throw', names() === 'Javelin');
        this.find(battle, 'palladyn').takeDamage(99);
        this.check('a gap in front lets him fight hand to hand', names() === 'Battleaxe,Javelin');
        const zawisza = this.find(battle, 'zawisza');
        this.check('and nobody in front means no limits', battle.targetsFor(zawisza, zawisza.weapons[0]).length === 7);
    }

    checkRisenOgreWhirlwind() {
        const heroes = new HeroCatalog().createParty(['zawisza', 'palladyn']);
        const ogre = new HeroCatalog().create('risen-ogre');
        ogre.master = heroes[1];
        const battle = new Battle([...heroes, ogre], new Bestiary().createGroup('imp', 6), new QueuedDice());
        battle.order = [ogre, ...battle.monsters];
        battle.openTurn();
        this.check('the risen ogre has no whirlwind on his 1st turn', !this.abilityOf(battle, 'whirlwind'));
        battle.openTurn();
        this.check('but on his 2nd he does', Boolean(this.abilityOf(battle, 'whirlwind')));
        battle.dice.load([1, 1, 1, 15, 1, 15, 1, 15, 1]);
        const strikes = battle.useAbility('whirlwind', battle.monsters[0]).filter(event => event.type === 'attack');
        this.check('he hits 2 monsters in the front column and 1 behind',
            strikes.map(strike => battle.monsters.indexOf(strike.target)).join() === '0,2,1');
        battle.turnIndex = 0;
        battle.openTurn();
        this.check('then he has to wait a turn', !this.abilityOf(battle, 'whirlwind'));
    }

    checkBombOwners() {
        const party = new HeroCatalog().createParty(['zawisza', 'dwarf-sg']);
        this.check('only Koshalek carries bombs, 3 of them',
            party.map(hero => hero.supplyOf('bomb')).join() === '0,3,0,0');
    }

    checkBombSides() {
        const battle = this.startFightWith(['dwarf-sg'], [['kobold', 8]], 'dwarf-sg');
        this.check('a bomb on the top side reaches the 2 top rows', this.namesOf(this.abilityOf(battle, 'bombTop').targets) === '1,2,3,4');
        this.check('a bomb on the bottom side reaches the 2 bottom rows', this.namesOf(this.abilityOf(battle, 'bombBottom').targets) === '5,6,7,8');
        battle.monsters.slice(0, 4).forEach(kobold => kobold.takeDamage(99));
        this.check('with 2 rows left there is only one way to toss it',
            this.namesOf(this.abilityOf(battle, 'bombTop').targets) === '5,6,7,8' && !this.abilityOf(battle, 'bombBottom'));
    }

    checkBombDamage() {
        const battle = this.startFightWith(['dwarf-sg'], [['rats', 6]], 'dwarf-sg');
        const koshalek = this.find(battle, 'dwarf-sg');
        battle.dice.load([1, 1, 2, 2, 3, 3, 6, 6]);
        const [event] = battle.useAbility('bombTop', battle.monsters[0]);
        this.check('its 2d6-2 damage is rolled for each enemy', event.hits.map(hit => hit.damage).join() === '0,2,4,10');
        this.check('swarms take it in full', battle.monsters.map(rats => rats.hp).join() === '24,22,20,14,24,24');
        this.check('a tossed bomb is spent and ends the turn', koshalek.supplyOf('bomb') === 2 && battle.currentFighter() !== koshalek);
    }

    checkBombsAgainstTheDragon() {
        const heroes = new HeroCatalog().createParty(['dwarf-sg']);
        const [koshalek, ...traitors] = heroes;
        traitors.forEach(traitor => {
            traitor.isHero = false;
        });
        const [dragon] = new Bestiary().createGroup('baron', 1);
        const battle = new DragonBattle([koshalek], dragon, traitors, new QueuedDice(), true);
        const keys = () => battle.bombTargets(koshalek, 'top').map(target => target.key).join();
        this.check('a bomb tossed at the dragon misses the dwarves behind the party', keys() === 'baron');
        dragon.hp = 0;
        this.check('once he is dead it reaches both dwarves', keys() === 'durgin,tolek');
    }

    checkAssassinate() {
        const battle = this.startFightWith(['kuba'], [['flameskull', 2]], 'kuba');
        const kuba = this.find(battle, 'kuba');
        this.check('Kuba cannot assassinate while visible', !this.abilityOf(battle, 'assassinate'));
        kuba.isInvisible = true;
        const [event] = battle.useAbility('assassinate', battle.monsters[1]);
        this.check('invisible, he kills at once', event.type === 'assassinate' && !battle.monsters[1].isAlive());
        this.check('and becomes visible again', !kuba.isInvisible);
        this.check('he can do it twice in the whole game', kuba.supplyOf('assassinate') === 1);
        kuba.spend('assassinate');
        kuba.isInvisible = true;
        this.check('but not a third time',
            !battle.abilityBook.availableFor(kuba).some(option => option.key === 'assassinate'));
    }

    checkAssassinateTargets() {
        const bestiary = new Bestiary();
        const bossKeys = Object.keys(bestiary.profiles).filter(key => bestiary.createGroup(key, 1)[0].isBoss);
        this.check('bosses are safe from him', bossKeys.join() === 'ogre,basilisk,troll,chimera,baron');
        const [, durgin, tolek] = new HeroCatalog().createParty(['kuba']);
        this.check('so is Durgin, but not Tolek', durgin.isBoss && !tolek.isBoss);
    }

    reachLastChamber(branchKey) {
        const expedition = this.expeditionIn(branchKey, ['lovelas', 'zawisza']);
        this.enterLastChamber(expedition);
        return expedition;
    }

    checkHangingStalactites() {
        const victimIn = branchKey => {
            const { chamber } = this.reachLastChamber(branchKey);
            const monster = chamber.monsterUnderStalactite();
            return monster === null ? 'none' : `${chamber.monsters.indexOf(monster)} ${monster.key}`;
        };
        this.check('a stalactite hangs over the lowest rats at the end of the Old gallery', victimIn('oldGallery') === '6 rats');
        this.check('another one over the lowest imp at the end of the Ore gallery', victimIn('oreGallery') === '6 imp');
        this.check('there is none over the chimera', victimIn('deepShaft') === 'none');
    }

    checkStalactiteShot() {
        const { chamber } = this.reachLastChamber('oreGallery');
        const heroes = new HeroCatalog().createParty(['lovelas', 'zawisza']);
        const battle = new Battle(heroes, chamber.monsters, new QueuedDice(), chamber);
        const [lovelas, zawisza] = heroes;
        const [secondLowest, lowest] = chamber.monsters.slice(-2);
        lowest.takeDamage(99);
        const victim = chamber.monsterUnderStalactite();
        this.check('it falls on the lowest enemy still alive', victim === secondLowest);
        const canShoot = hero => battle.abilityBook.availableFor(hero).some(option => option.key === 'stalactite');
        this.check('only Lovelas can shoot the stalactite', canShoot(lovelas) && !canShoot(zawisza));
        battle.dice.load([1]);
        battle.abilityBook.use('stalactite', lovelas, victim);
        this.check('he misses only on a natural 1 and can try again', victim.isAlive() && canShoot(lovelas));
        battle.dice.load([2]);
        battle.abilityBook.use('stalactite', lovelas, victim);
        this.check('a natural 2 brings it down and kills', !victim.isAlive() && !canShoot(lovelas));
    }
}
