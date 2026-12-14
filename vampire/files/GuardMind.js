class GuardMind {
    constructor(fight, random) {
        this.fight = fight;
        this.random = random;
    }

    placeZombies() {}

    planClash() {
        return Array.from({ length: this.fight.actionsPerClash }, () => ({ chip: 'zombie', targets: [this.pickHunter()] }));
    }

    pickHunter() {
        const hunters = this.fight.activeHunters();
        return hunters[Math.floor(this.random() * hunters.length)].key;
    }
}
