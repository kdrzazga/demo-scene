class VampireBattle {
    createFight(random) {
        return new Fight(this.fightingHunters(), this.vampire, this.isNight, this.zombieCount, random);
    }

    createMind(fight, random) {
        return new VampireMind(fight, random);
    }

    createNarrator(hunters) {
        return new FightNarrator(hunters);
    }
}
