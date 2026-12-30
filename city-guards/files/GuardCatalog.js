class GuardCatalog {
    constructor() {
        this.profiles = [
            {
                key: 'olaf',
                name: 'Olaf',
                description: 'Human Fighter 2',
                look: 'olaf',
                row: 1,
                maxHp: 20,
                armorClass: 18,
                initiative: 2,
                passivePerception: 11,
                skills: { insight: 3, deception: 0, intimidation: 2, sleightOfHand: 2, stealth: 2 },
                saves: { dexterity: 2, constitution: 4, wisdom: 1 },
                weapons: [
                    { name: 'Longsword', isRanged: false, attackBonus: 5, damage: '1d8+5', attacks: 1 },
                    { name: 'Javelin', isRanged: true, attackBonus: 5, damage: '1d6+3', attacks: 1 }
                ],
                supplies: { secondWind: 1, healingPotion: 1, smokeGrenade: 2 }
            },
            {
                key: 'elandor',
                name: 'Elandor',
                description: 'High Elf Fighter 2',
                look: 'elandor',
                row: 1,
                maxHp: 20,
                armorClass: 16,
                initiative: 3,
                passivePerception: 13,
                skills: { insight: 3, deception: -1, intimidation: 1, sleightOfHand: 3, stealth: 3 },
                saves: { dexterity: 3, constitution: 4, wisdom: 1 },
                weapons: [
                    { name: 'Two blades', isRanged: false, attackBonus: 5, damage: '1d6+3', attacks: 2 },
                    { name: 'Poison Spray', isRanged: true, isShortRanged: true, isMagic: true, save: 'constitution', saveDifficulty: 10, damage: '1d12', attacks: 1 }
                ],
                supplies: { healingPotion: 1, fireballScroll: 2 }
            },
            {
                key: 'teksasu',
                name: 'Strażnik Teksasu',
                description: 'Wood Elf Artificer 2',
                look: 'teksasu',
                row: 2,
                maxHp: 17,
                armorClass: 20,
                initiative: 2,
                passivePerception: 13,
                skills: { insight: 1, deception: -1, intimidation: 1, sleightOfHand: 2, stealth: 2 },
                saves: { dexterity: 2, constitution: 4, wisdom: 1 },
                weapons: [
                    { name: 'Light Crossbow', isRanged: true, attackBonus: 4, damage: '1d8+2', attacks: 1 },
                    { name: 'Fire Bolt', isRanged: true, isMagic: true, isFire: true, attackBonus: 4, damage: '1d10', attacks: 1 },
                    { name: 'Quarterstaff', isRanged: false, attackBonus: 2, damage: '1d6', attacks: 1 }
                ],
                supplies: { healingPotion: 1 }
            },
            {
                key: 'jerzy',
                name: 'Jerzy',
                description: 'Human Rogue 2',
                look: 'jerzy',
                row: 2,
                maxHp: 17,
                armorClass: 14,
                initiative: 3,
                passivePerception: 10,
                hasSneakAttack: true,
                skills: { insight: 2, deception: 3, intimidation: 3, sleightOfHand: 7, stealth: 7 },
                saves: { dexterity: 5, constitution: 2, wisdom: 0 },
                weapons: [
                    { name: 'Shortbow', isRanged: true, attackBonus: 5, damage: '1d6+3', attacks: 1 },
                    { name: 'Dagger', isRanged: false, attackBonus: 5, damage: '1d4+3', attacks: 1 }
                ],
                supplies: { healingPotion: 1, poisonGrenade: 2 }
            }
        ];
    }

    createSquad() {
        return this.profiles.map(profile => new Guard(profile));
    }
}
