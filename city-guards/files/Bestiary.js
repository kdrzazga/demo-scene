class Bestiary {
    constructor() {
        this.profiles = {
            goblin: {
                key: 'goblin',
                name: 'Goblin',
                description: 'Attacks, then hides',
                look: 'goblin',
                row: 1,
                maxHp: 7,
                armorClass: 12,
                initiative: 2,
                stealth: 6,
                shots: 3,
                saves: { dexterity: 2, constitution: 0, wisdom: -1 },
                weapons: [
                    { name: 'Dagger', isRanged: false, attackBonus: 4, damage: '1d4+2', attacks: 1 },
                    { name: 'Thrown dagger', isRanged: true, attackBonus: 4, damage: '1d4+2', attacks: 1 }
                ]
            },
            giantRat: {
                key: 'giantRat',
                name: 'Giant rat',
                description: 'Attacks with advantage in a pack',
                look: 'giantRat',
                row: 1,
                maxHp: 7,
                armorClass: 12,
                initiative: 2,
                fightsInPack: true,
                saves: { dexterity: 2, constitution: 0, wisdom: 0 },
                weapons: [{ name: 'Bite', isRanged: false, attackBonus: 4, damage: '1d4+2', attacks: 1 }]
            },
            ratSwarm: {
                key: 'ratSwarm',
                name: 'Swarm of rats',
                description: 'Weapons do half damage, magic does not',
                look: 'ratSwarm',
                row: 1,
                maxHp: 24,
                armorClass: 10,
                initiative: 0,
                isSwarm: true,
                saves: { dexterity: 0, constitution: -1, wisdom: 0 },
                weapons: [{ name: 'Bites', isRanged: false, attackBonus: 2, damage: '2d6', weakenedDamage: '1d6', attacks: 1 }]
            },
            spider: {
                key: 'spider',
                name: 'Spider',
                description: 'Small, but its bite is poisonous',
                look: 'spider',
                row: 1,
                maxHp: 1,
                armorClass: 12,
                initiative: 2,
                saves: { dexterity: 2, constitution: -1, wisdom: 0 },
                weapons: [{
                    name: 'Bite', isRanged: false, attackBonus: 4, damage: '1d1', attacks: 1,
                    poison: { saveDifficulty: 9, damage: '1d4' }
                }]
            },
            lizard: {
                key: 'lizard',
                name: 'Lizard',
                description: 'Harmless, but there are many',
                look: 'lizard',
                row: 1,
                maxHp: 2,
                armorClass: 10,
                initiative: 0,
                saves: { dexterity: 0, constitution: 0, wisdom: -1 },
                weapons: [
                    { name: 'Bite', isRanged: false, attackBonus: 2, damage: '1d1', attacks: 1 }
                ]
            },
            centipede: {
                key: 'centipede',
                name: 'Giant centipede',
                description: 'Its poison weakens the next attack',
                look: 'centipede',
                row: 1,
                maxHp: 9,
                armorClass: 14,
                initiative: 2,
                saves: { dexterity: 2, constitution: 1, wisdom: -2 },
                weapons: [
                    { name: 'Bite', isRanged: false, attackBonus: 4, damage: '1d4+2', attacks: 1, isVenomous: true }
                ]
            },
            kobold: {
                key: 'kobold',
                name: 'Kobold',
                description: 'Attacks with advantage in a pack',
                look: 'kobold',
                row: 1,
                maxHp: 5,
                armorClass: 12,
                initiative: 2,
                looks: ['kobold', 'koboldScarred'],
                shots: Infinity,
                fightsInPack: true,
                saves: { dexterity: 2, constitution: -1, wisdom: -1 },
                weapons: [
                    { name: 'Dagger', isRanged: false, attackBonus: 4, damage: '1d4+2', attacks: 1 },
                    { name: 'Sling', isRanged: true, attackBonus: 4, damage: '1d4+2', attacks: 1 }
                ]
            },
            bandit: {
                key: 'bandit',
                name: 'Bandit',
                description: 'Pays for his life when he is the last one',
                look: 'bandit',
                row: 1,
                maxHp: 11,
                armorClass: 12,
                initiative: 1,
                shots: Infinity,
                offersBribe: true,
                saves: { dexterity: 1, constitution: 1, wisdom: 0 },
                weapons: [
                    { name: 'Scimitar', isRanged: false, attackBonus: 3, damage: '1d6+1', attacks: 1 },
                    { name: 'Light Crossbow', isRanged: true, attackBonus: 3, damage: '1d8+1', attacks: 1 }
                ]
            },
            banditLeader: {
                key: 'banditLeader',
                name: 'Bandit leader',
                description: 'Two swords, and money for a bribe',
                look: 'banditLeader',
                row: 1,
                maxHp: 22,
                armorClass: 14,
                initiative: 2,
                offersBribe: true,
                saves: { dexterity: 4, constitution: 2, wisdom: 2 },
                weapons: [
                    { name: 'Two swords', isRanged: false, attackBonus: 4, damage: '1d6+2', attacks: 2 }
                ]
            },
            giantLizard: {
                key: 'giantLizard',
                name: 'Giant lizard',
                description: 'A strong bite, nothing more',
                look: 'giantLizard',
                row: 1,
                maxHp: 19,
                armorClass: 12,
                initiative: 1,
                saves: { dexterity: 1, constitution: 2, wisdom: 0 },
                weapons: [
                    { name: 'Bite', isRanged: false, attackBonus: 4, damage: '1d8+2', attacks: 1 }
                ]
            },
            youngTroll: {
                key: 'youngTroll',
                name: 'Young troll',
                description: 'Heals 5 HP a turn unless burned',
                look: 'youngTroll',
                row: 1,
                maxHp: 40,
                armorClass: 13,
                initiative: 1,
                regeneration: 5,
                saves: { dexterity: 1, constitution: 4, wisdom: -1 },
                weapons: [
                    { name: 'Bite', isRanged: false, attackBonus: 5, damage: '1d6+3', attacks: 1 },
                    { name: 'Claws', isRanged: false, attackBonus: 5, damage: '1d6+3', attacks: 1 }
                ]
            },
            shaman: {
                key: 'shaman',
                name: 'Goblin shaman',
                description: 'Magic for one or two guards',
                look: 'shaman',
                row: 2,
                maxHp: 7,
                armorClass: 10,
                initiative: 1,
                saves: { dexterity: 1, constitution: 0, wisdom: 2 },
                weapons: [
                    { name: 'Dagger', isRanged: false, attackBonus: 3, damage: '1d4+1', attacks: 1 }
                ],
                spells: { sewerFire: 2, weakeningHex: 1 }
            }
        };
    }

    createOpponent(guard) {
        const opponent = new Monster({
            key: guard.key,
            name: guard.name,
            description: 'He does not believe you',
            look: guard.look,
            row: 1,
            maxHp: guard.maxHp,
            armorClass: guard.armorClass,
            initiative: guard.initiative,
            shots: Infinity,
            saves: guard.saves,
            weapons: [guard.weapons[0]]
        }, 1, 1);
        opponent.hp = guard.hp;
        return opponent;
    }

    createFugitive({ name, key, isBeaten }) {
        return new Monster({
            key: 'fugitive',
            name,
            description: 'He killed Zuza and Haselbach',
            look: `${key}Armed`,
            row: 1,
            maxHp: isBeaten ? 24 : 18,
            armorClass: 13,
            initiative: 2,
            saves: { dexterity: 2, constitution: 1, wisdom: 0 },
            weapons: [{ name: 'Two daggers', isRanged: false, attackBonus: 5, damage: '1d4+3', attacks: 2 }]
        }, 1, 1);
    }

    createGroup(key, count) {
        return Array.from({ length: count }, (_, index) => new Monster(this.profiles[key], index + 1, count));
    }
}
