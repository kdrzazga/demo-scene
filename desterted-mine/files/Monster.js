class Monster extends Combatant {
    constructor(profile, number, groupSize) {
        super({ ...profile, row: 1, initiative: profile.dexterity * 2 });
        this.name = groupSize > 1 ? `${profile.name} ${number}` : profile.name;
        this.description = profile.description;
        this.regeneration = profile.regeneration ?? 0;
        this.breath = profile.breath ?? null;
        this.gaze = profile.gaze ?? null;
    }

    isBreathDue() {
        return this.isDue(this.breath);
    }
}
