class SkeletonFightScene extends BattleScene {
    currentExpedition() {
        const expedition = new Expedition(new Dice(), this.mercenaryKeys, 'oldGallery');
        expedition.branch.chamber = new Chamber(1, false);
        expedition.branch.chamber.monsters = new Bestiary().createGroup('skeleton', 2 + expedition.dice.roll(2));
        return expedition;
    }

    leaveBattlefield() {
        this.scene.restart();
    }

    goToEnding() {
        this.scene.restart();
    }
}
