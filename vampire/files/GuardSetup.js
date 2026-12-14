class GuardSetup extends EncounterSetup {
    constructor(hunt) {
        super(hunt);
        this.guard = new Combatant({ key: 'guard', name: 'Zombie guard', maxHp: hunt.guardMaxHp, chipCopies: {} });
        this.guard.hp = hunt.guards[hunt.encounter.city];
    }

    createFight(random) {
        return new GuardFight(this.fightingHunters(), this.guard, this.isNight, random);
    }

    createMind(fight, random) {
        return new GuardMind(fight, random);
    }

    createNarrator(hunters) {
        return new GuardNarrator(hunters);
    }
}
