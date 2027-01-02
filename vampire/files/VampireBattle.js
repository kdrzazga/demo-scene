class VampireBattle {
    createFight(random) {
        const fight = new Fight(this.fightingHunters(), this.vampire, this.isNight, this.zombieCount, random, this.ruleset);
        fight.limitScares(this.scareFightsLeft);
        return fight;
    }

    fightScene() {
        return this.humanSide === 'vampire' ? 'VampireFightScene' : 'FightScene';
    }

    createMind(fight, random) {
        const mind = this.humanSide === 'vampire' ? new HunterMind(fight, random) : new VampireMind(fight, random);
        mind.hunterTeamHp = this.hunterTeam().reduce((sum, hunter) => sum + hunter.maxHp, 0);
        return mind;
    }

    createNarrator(hunters) {
        return new FightNarrator(hunters);
    }
}
