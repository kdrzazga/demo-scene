class Bestiary {
    constructor() {
        this.profiles = {
            skeleton: {
                key: 'skeleton',
                name: 'Skeleton',
                description: 'Any hit destroys it',
                look: 'skeleton',
                maxHp: 1,
                armorClass: 13,
                dexterity: 2,
                weapons: [
                    { name: 'Shortsword', isRanged: false, attackBonus: 4, damage: '1d6+2', attacks: 1 }
                ]
            },
            kobold: {
                key: 'kobold',
                name: 'Kobold',
                description: 'Bolder in a pack',
                look: 'kobold',
                maxHp: 5,
                armorClass: 12,
                dexterity: 2,
                weapons: [
                    { name: 'Dagger', isRanged: false, attackBonus: 4, damage: '1d4+2', attacks: 1 }
                ],
                passives: ['packTactics']
            },
            bats: {
                key: 'bats',
                name: 'Swarm of bats',
                description: 'Weapons deal half damage',
                look: 'bats',
                maxHp: 22,
                armorClass: 12,
                dexterity: 2,
                weapons: [
                    { name: 'Bites', isRanged: false, attackBonus: 4, damage: '2d4', weakenedDamage: '1d4', attacks: 1 }
                ],
                passives: ['swarm']
            },
            rats: {
                key: 'rats',
                name: 'Swarm of rats',
                description: 'Weapons deal half damage',
                look: 'rats',
                maxHp: 24,
                armorClass: 10,
                dexterity: 0,
                weapons: [
                    { name: 'Bites', isRanged: false, attackBonus: 2, damage: '2d6', weakenedDamage: '1d6', attacks: 1 }
                ],
                passives: ['swarm']
            },
            insects: {
                key: 'insects',
                name: 'Swarm of insects',
                description: 'Weapons deal half damage',
                look: 'insects',
                maxHp: 22,
                armorClass: 12,
                dexterity: 1,
                weapons: [
                    { name: 'Bites', isRanged: false, attackBonus: 3, damage: '4d4', weakenedDamage: '2d4', attacks: 1 }
                ],
                passives: ['swarm']
            },
            quippers: {
                key: 'quippers',
                name: 'Swarm of quippers',
                description: 'Weapons deal half damage',
                look: 'quippers',
                maxHp: 28,
                armorClass: 13,
                dexterity: 3,
                weapons: [
                    { name: 'Bites', isRanged: false, attackBonus: 5, damage: '4d6', weakenedDamage: '2d6', attacks: 1 }
                ],
                passives: ['swarm']
            },
            lemure: {
                key: 'lemure',
                name: 'Lemure',
                description: 'Slow, shapeless devil',
                look: 'lemure',
                maxHp: 13,
                armorClass: 7,
                dexterity: -3,
                weapons: [
                    { name: 'Fist', isRanged: false, attackBonus: 3, damage: '1d4', attacks: 1 }
                ]
            },
            imp: {
                key: 'imp',
                name: 'Imp',
                description: 'Its sting is venomous',
                look: 'imp',
                maxHp: 10,
                armorClass: 13,
                dexterity: 3,
                weapons: [
                    {
                        name: 'Sting', isRanged: false, attackBonus: 5, damage: '1d4+3', attacks: 1,
                        venom: { saveDifficulty: 11, damage: '2d6' }
                    }
                ]
            },
            ogre: {
                key: 'ogre',
                name: 'Ogre',
                description: 'Slow, but hits very hard',
                look: 'ogre',
                isBoss: true,
                maxHp: 59,
                armorClass: 11,
                dexterity: -1,
                weapons: [
                    { name: 'Greatclub', isRanged: false, attackBonus: 6, damage: '2d8+4', attacks: 1 }
                ],
                whirlwind: {
                    firstTurn: 1, everyTurns: 2, frontTargets: 2, secondRowTargets: 1,
                    weapon: { name: 'Club whirlwind', isRanged: false, attackBonus: 6, damage: '1d4+2', attacks: 1 }
                }
            },
            basilisk: {
                key: 'basilisk',
                name: 'Basilisk',
                description: 'Its gaze turns to stone',
                look: 'basilisk',
                isBoss: true,
                maxHp: 52,
                armorClass: 15,
                dexterity: -1,
                weapons: [
                    { name: 'Bite', isRanged: false, attackBonus: 5, damage: '2d6+3', extraDamage: { formula: '2d6', kind: 'poison' }, attacks: 1 }
                ],
                gaze: { saveDifficulty: 12 }
            },
            flameskull: {
                key: 'flameskull',
                name: 'Flameskull',
                description: 'Its rays reach every row',
                look: 'flameskull',
                maxHp: 40,
                armorClass: 13,
                dexterity: 3,
                weapons: [
                    { name: 'Fire Ray', isRanged: true, attackBonus: 5, damage: '3d6', attacks: 2 }
                ]
            },
            troll: {
                key: 'troll',
                name: 'Troll',
                description: 'Regenerates 10 HP in the dark',
                look: 'troll',
                isBoss: true,
                maxHp: 84,
                armorClass: 15,
                dexterity: 1,
                weapons: [
                    { name: 'Bite', isRanged: false, attackBonus: 7, damage: '1d4+2', attacks: 1 },
                    { name: 'Claws', isRanged: false, attackBonus: 7, damage: '1d4', attacks: 2 }
                ],
                regeneration: 10
            },
            chimera: {
                key: 'chimera',
                name: 'Chimera',
                description: 'Breathes fire every 3rd turn',
                look: 'chimera',
                isBoss: true,
                maxHp: 114,
                armorClass: 14,
                dexterity: 0,
                weapons: [
                    { name: 'Bite', isRanged: false, attackBonus: 7, damage: '2d6+4', attacks: 1 },
                    { name: 'Horns', isRanged: false, attackBonus: 7, damage: '1d12+4', attacks: 1 },
                    { name: 'Claws', isRanged: false, attackBonus: 7, damage: '2d6+4', attacks: 1 }
                ],
                breath: { firstTurn: 2, everyTurns: 3, damage: '5d8', saveDifficulty: 15, lastRowReached: 2 }
            },
            baron: {
                key: 'baron',
                name: 'Red dragon',
                description: 'Lies on every coin he ever took',
                look: 'baron',
                isBoss: true,
                maxHp: 75,
                armorClass: 17,
                dexterity: 0,
                constitution: 3,
                weapons: [
                    {
                        name: 'Bite', isRanged: false, attackBonus: 6, damage: '1d10+2', attacks: 2,
                        extraDamage: { formula: '1d4', kind: 'fire' }
                    }
                ],
                breath: { firstTurn: 1, everyTurns: 3, damage: '6d8', saveDifficulty: 13, lastRowReached: 2, ignoresWeaken: true }
            }
        };
    }

    createGroup(key, count) {
        return Array.from({ length: count }, (_, index) => new Monster(this.profiles[key], index + 1, count));
    }
}
