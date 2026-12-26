class Expedition {
    constructor(dice, mercenaryKeys, branchKey, reserveKeys = []) {
        this.dice = dice;
        this.heroes = new HeroCatalog().createParty(mercenaryKeys);
        this.mercenaries = this.heroes.filter(hero => hero.isMercenary);
        this.dwarves = this.heroes.filter(hero => !hero.isMercenary);
        this.hiredCount = mercenaryKeys.length + reserveKeys.length;
        this.reserves = reserveKeys.map(key => new HeroCatalog().create(key));
        this.purse = { gold: 0, silver: 0, copper: 0 };
        this.wages = 18;
        this.reducedWages = 9;
        this.dwarfGold = this.wages;
        this.isSettled = false;
        this.pocketCoppers = {};
        this.castleProgress = 0;
        this.tavernVisits = 0;
        this.lowestGoldRoll = 19;
        this.vialsFound = 0;
        this.guaranteedVials = 2;
        this.hasScroll = false;
        this.scrollDamage = 1;
        this.inedibleKeys = ['skeleton'];
        this.partyBurntOnEntry = ['dwarf-sg', 'lovelas', 'palladyn', 'zawisza'];
        this.objectionsLeft = 3;
        this.objectionsRaised = 0;
        this.hasScouted = false;
        this.hasSpottedRings = false;
        this.branches = {};
        this.logLines = [];
        this.caveSeed = Math.random();
        this.abilityBook = new AbilityBook(this);
        this.trapTable = new TrapTable(dice);
        this.lootTable = new LootTable(dice);
        this.branchKeys = new EncounterTable(dice).branchKeys();
        this.firstBranchKeys = ['oldGallery', 'oreGallery'];
        this.startBranch(branchKey);
    }

    startBranch(branchKey) {
        this.branches[branchKey] ??= new Branch(branchKey, this.dice);
        this.branch = this.branches[branchKey];
        this.branch.returnToEntrance();
    }

    isBranchClear(branchKey) {
        return Boolean(this.branches[branchKey]?.isClear());
    }

    hasSkippedMine() {
        return !this.branchKeys.some(key => this.isBranchClear(key));
    }

    isBurntOnEntry() {
        const partyKeys = this.livingMercenaries().map(hero => hero.key).sort();
        return this.hasSkippedMine() && partyKeys.join() === this.partyBurntOnEntry.join();
    }

    isMineClear() {
        return this.branchKeys.every(key => this.isBranchClear(key));
    }

    openBranchKeys() {
        const areFirstClear = this.firstBranchKeys.every(key => this.isBranchClear(key));
        return areFirstClear ? this.branchKeys : this.firstBranchKeys;
    }

    nextBranchKey() {
        return this.branchKeys[this.branchKeys.indexOf(this.branch.key) + 1] ?? null;
    }

    get chamber() {
        return this.branch.chamber;
    }

    livingHeroes() {
        return this.heroes.filter(hero => hero.isAlive());
    }

    livingPeople() {
        return this.livingHeroes().filter(hero => !hero.isServant);
    }

    livingMercenaries() {
        return this.mercenaries.filter(hero => hero.isAlive());
    }

    isLost() {
        return this.livingMercenaries().length === 0;
    }

    isOver() {
        return this.isLost() && this.reserves.length === 0;
    }

    hasVacancy() {
        return this.reserves.length > 0 && this.livingMercenaries().length < this.mercenaries.length;
    }

    fetchReserve(reserve) {
        const place = this.mercenaries.findIndex(hero => !hero.isAlive());
        const fallen = this.mercenaries[place];
        this.recoverVials();
        this.mercenaries[place] = reserve;
        this.heroes[this.heroes.indexOf(fallen)] = reserve;
        this.reserves = this.reserves.filter(waiting => waiting !== reserve);
        reserve.vials.push(...fallen.vials);
        fallen.vials = [];
        this.recoverVials();
        this.collectCoppers(reserve);
    }

    emptyPockets(pocketCoppers) {
        this.pocketCoppers = pocketCoppers;
        this.mercenaries.forEach(hero => this.collectCoppers(hero));
    }

    collectCoppers(hero) {
        this.purse.copper += this.pocketCoppers[hero.key] ?? 0;
    }

    isDurginAlive() {
        return this.dwarves.some(dwarf => dwarf.key === 'durgin' && dwarf.isAlive());
    }

    vialCount() {
        return this.vialCarriers().reduce((count, carrier) => count + carrier.vials.length, 0);
    }

    needsSettling() {
        return this.isMineClear() && !this.isSettled;
    }

    sellVials() {
        this.vialCarriers().forEach(carrier => {
            carrier.vials = [];
        });
        this.receiveWages(this.dwarfGold);
    }

    refuseSale() {
        this.receiveWages(this.reducedWages);
        if (this.objectionsLeft <= 1) return;
        this.objectionsRaised += this.objectionsLeft - 1;
        this.objectionsLeft = 1;
    }

    receiveWages(gold) {
        this.purse.gold += gold;
        this.dwarfGold -= gold;
        this.isSettled = true;
    }

    survivors() {
        return [...this.livingMercenaries(), ...this.reserves];
    }

    fallenCount() {
        return this.hiredCount - this.survivors().length;
    }

    shareInCoppers() {
        const { gold, silver, copper } = this.purse;
        return Math.floor((gold * 100 + silver * 10 + copper) / Math.max(1, this.survivors().length));
    }

    raiseObjection() {
        if (!this.isDurginAlive() || this.objectionsLeft === 0) return null;
        this.objectionsLeft--;
        return this.objectionsRaised++;
    }

    scout() {
        if (this.hasScouted) return null;
        return this.livingMercenaries().find(hero => hero.supplyOf('invisibility') > 0) ?? null;
    }

    sendScout() {
        const scout = this.scout();
        scout.spend('invisibility');
        this.hasScouted = true;
        const check = scout.lookForRings(this.dice);
        this.hasSpottedRings = check.isSuccess;
        return { scout, check };
    }

    betray() {
        const traitors = this.livingPeople().filter(hero => !hero.isMercenary);
        this.heroes = this.heroes.filter(hero => !traitors.includes(hero));
        traitors.forEach(traitor => {
            traitor.isHero = false;
        });
        return traitors;
    }

    springTrap() {
        const trap = this.trapTable.spring(this);
        this.recoverVials();
        return { ...trap, collapsed: this.collapseServants() };
    }

    search(searcher) {
        const result = this.isVialDue()
            ? this.revealVials(searcher)
            : this.lootTable.search(searcher, this.chamber, this);
        this.vialsFound += result.find.vials?.length ?? 0;
        return result;
    }

    isVialDue() {
        return this.nextBranchKey() === null && this.chamber.isLast && this.vialsFound === 0;
    }

    revealVials(searcher) {
        this.chamber.isSearched = true;
        const find = this.lootTable.createVials(this.guaranteedVials);
        return { searcher, check: null, lootRoll: null, mining: null, find };
    }

    collapseServants() {
        const collapsed = this.heroes.filter(hero => hero.hasLostMaster());
        collapsed.forEach(servant => servant.takeDamage(servant.hp));
        return collapsed;
    }

    searchBody() {
        this.chamber.isBodySearched = true;
        this.hasScroll = true;
    }

    scrollReader() {
        if (!this.hasScroll || !this.chamber.isOgreLair) return null;
        return this.livingPeople().find(hero => hero.hasPassive('readsScroll')) ?? null;
    }

    readScroll() {
        const reader = this.scrollReader();
        this.hasScroll = false;
        const isAbsorbed = reader.takeDamage(this.scrollDamage) === 0;
        if (reader.isAlive()) this.raiseOgre(reader);
        this.recoverVials();
        return { target: reader, damage: this.scrollDamage, isAbsorbed, hpAfter: reader.hp, hasRaisedOgre: reader.isAlive() };
    }

    raiseOgre(master) {
        master.becomeNecromancer();
        const ogre = new HeroCatalog().create('risen-ogre');
        ogre.master = master;
        this.heroes.push(ogre);
        this.chamber.isOgreRisen = true;
    }

    lightBearer() {
        if (this.chamber.isLightTried) return null;
        return this.livingHeroes().find(hero => hero.hasPassive('produceFlame')) ?? null;
    }

    tryToLight() {
        const bearer = this.lightBearer();
        return { bearer, check: this.chamber.tryToLight(bearer, this.dice) };
    }

    lookForGoldOnce() {
        if (this.chamber.isGoldSought) return [];
        this.chamber.isGoldSought = true;
        return this.lookForGold();
    }

    lookForGold() {
        return this.livingPeople().map(hero => {
            const natural = this.dice.roll(20);
            const hasFound = natural >= this.lowestGoldRoll;
            if (hasFound && hero.isMercenary) this.purse.gold++;
            if (hasFound && !hero.isMercenary) this.dwarfGold++;
            return { hero, natural, hasFound };
        });
    }

    healingOptions() {
        const options = this.livingHeroes().flatMap(user =>
            this.abilityBook.healingFor(user).map(option => ({ ...option, user })));
        return options.filter((option, index) =>
            index === options.findIndex(other => other.owner === option.owner && other.key === option.key));
    }

    vialCarriers() {
        return this.livingHeroes().filter(hero => hero.vials.length > 0);
    }

    passVial(giver, receiver) {
        receiver.vials.push(giver.vials.pop());
    }

    recoverVials() {
        const heir = this.livingMercenaries()[0];
        if (!heir) return;
        for (const fallen of this.mercenaries.filter(hero => !hero.isAlive())) {
            heir.vials.push(...fallen.vials);
            fallen.vials = [];
        }
    }

    endBattle(isWon = false) {
        this.heroes.forEach(hero => hero.leaveBattle());
        this.recoverVials();
        const honorable = this.livingHeroes().find(hero => hero.hasPassive('honorableFighter'));
        return isWon && honorable?.winHonorably() ? honorable : null;
    }

    hungryFeaster() {
        return this.livingPeople().find(hero => hero.hasPassive('feastsOnCorpses') && hero.isWounded()) ?? null;
    }

    edibleAmong(fallen) {
        return fallen.filter(fighter => !this.inedibleKeys.includes(fighter.key));
    }

    feast(feaster, corpses) {
        const natural = this.dice.roll(4);
        return { natural, amount: feaster.heal(natural + corpses.length) };
    }

    witnessesOf(feaster) {
        return this.livingPeople().filter(hero => hero !== feaster);
    }

    describePurse() {
        return `Purse: ${this.purse.gold} gold, ${this.purse.silver} silver, ${this.purse.copper} copper`;
    }
}
