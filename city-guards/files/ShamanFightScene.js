class ShamanFightScene extends BattleScene {
    createBattle() {
        const dice = new Dice();
        const bestiary = new Bestiary();
        const guards = new GuardCatalog().createSquad();
        guards[0].amulet = new Amulet();
        const goblinCount = 2 + dice.roll(2);
        return new Battle(guards, [...bestiary.createGroup('goblin', goblinCount), ...bestiary.createGroup('shaman', 1)], dice);
    }

    leaveBattlefield() {
        this.scene.restart();
    }
}
