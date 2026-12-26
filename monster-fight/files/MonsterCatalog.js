class MonsterCatalog {
    createAll(basicHp) {
        return [
            new WawelDragon(basicHp), new DonkeyMonkey(basicHp), new Basilisk(basicHp),
            new GoldenDuck(basicHp), new BatCat(basicHp), new MoleTroll(basicHp)
        ];
    }
}
