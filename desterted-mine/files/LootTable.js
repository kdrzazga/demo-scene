class LootTable {
    constructor(dice) {
        this.dice = dice;
        this.searchDifficulty = 12;
        this.miningDifficulty = 10;
        this.lowestVialRoll = 5;
        this.vialCount = '1d2';
        this.junk = ['mouldy rags', 'mouse droppings', 'fish bones', 'a toadstool'];
        this.nothing = { text: 'nothing' };
    }

    search(searcher, chamber, expedition) {
        chamber.isSearched = true;
        const check = this.dice.check(searcher.perception, this.searchDifficulty, chamber.isLit);
        if (!check.isSuccess) return { searcher, check, lootRoll: null, mining: null, find: this.nothing };
        const lootRoll = this.dice.roll(6);
        const mining = lootRoll >= this.lowestVialRoll ? this.testMining(expedition) : null;
        const find = this.findFor(lootRoll, mining);
        if (find.coin) expedition.purse[find.coin]++;
        return { searcher, check, lootRoll, mining, find };
    }

    findFor(lootRoll, mining) {
        if (lootRoll >= this.lowestVialRoll) return this.findVials(mining);
        if (lootRoll === 4) return { coin: 'silver', text: this.dice.pick(['a silver coin', 'a lump of silver']) };
        if (lootRoll === 3) return { coin: 'copper', text: this.dice.pick(['a copper coin', 'a lump of copper ore']) };
        if (lootRoll === 2 && this.dice.roll(2) === 2) return { text: this.dice.pick(this.junk) };
        return this.nothing;
    }

    findVials(mining) {
        if (!mining) return { text: 'something red in the rock, but no miner is left to dig it out' };
        if (!mining.check.isSuccess) return { text: 'something red in the rock, but it stays there' };
        return this.createVials(this.dice.rollFormula(this.vialCount));
    }

    createVials(count) {
        return {
            vials: Array.from({ length: count }, () => new Vial(true)),
            text: count > 1 ? `${count} vials of dragon's blood` : 'a vial of dragon\'s blood'
        };
    }

    testMining(expedition) {
        const miner = expedition.livingHeroes().find(hero => hero.mining !== undefined);
        return miner ? { miner, check: this.dice.check(miner.mining, this.miningDifficulty) } : null;
    }
}
