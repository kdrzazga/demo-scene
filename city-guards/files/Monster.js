class Monster extends Fighter {
    constructor(profile, number, groupSize) {
        super(profile);
        this.name = groupSize > 1 ? `${profile.name} ${number}` : profile.name;
        this.stealth = profile.stealth ?? null;
        this.look = profile.looks ? profile.looks[(number - 1) % profile.looks.length] : profile.look;
        this.shotsLeft = profile.shots ?? 0;
        this.regeneration = profile.regeneration ?? 0;
        this.offersBribe = Boolean(profile.offersBribe);
        this.spells = profile.spells ? { ...profile.spells } : null;
        this.lastSpell = null;
        this.surrenderBelow = 0;
        this.hidesBehindOthers = false;
        this.fightsInPack = Boolean(profile.fightsInPack);
        this.isSwarm = Boolean(profile.isSwarm);
    }

    meleeWeapons() {
        return this.weapons.filter(weapon => !weapon.isRanged);
    }

    rangedWeapon() {
        return this.weapons.find(weapon => weapon.isRanged);
    }

    isCaster() {
        return this.spells !== null;
    }
}
