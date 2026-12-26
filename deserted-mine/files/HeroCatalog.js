class HeroCatalog {
    constructor() {
        this.profiles = [
            {
                key: 'zawisza',
                name: 'Zawisza Czarny',
                description: 'Human Fighter 5',
                look: 'zawisza',
                isMercenary: true,
                row: 1,
                maxHp: 44,
                armorClass: 18,
                dexterity: 1,
                constitution: 2,
                initiative: 2,
                perception: 1,
                weapons: [
                    { name: 'Longsword', isRanged: false, attackBonus: 7, damage: '1d8+4', attacks: 2 },
                    { name: 'Javelin', isRanged: true, attackBonus: 7, damage: '1d6+4', attacks: 1 }
                ],
                strength: 18,
                passives: ['knightsArmor', 'honorableFighter'],
                supplies: { secondWind: 1 }
            },
            {
                key: 'palladyn',
                name: '(P)Alladyn',
                description: 'Human Paladin 5',
                look: 'palladyn',
                isMercenary: true,
                row: 1,
                maxHp: 29,
                armorClass: 18,
                dexterity: 0,
                constitution: -1,
                initiative: 0,
                perception: 0,
                intelligence: 10,
                weapons: [
                    { name: 'Battleaxe', isRanged: false, attackBonus: 5, damage: '1d8+2', attacks: 2 },
                    { name: 'Sacred Flame', isRanged: true, saveDifficulty: 10, damage: '2d4', attacks: 1 }
                ],
                passives: ['knightsArmor', 'readsScroll'],
                supplies: { holyWater: 5, magicShield: 3, weaken: 2, slow: 4, paralyze: 2 }
            },
            {
                key: 'lump',
                name: 'Lump',
                description: 'Halfling Fighter 4',
                look: 'lump',
                isMercenary: true,
                row: 1,
                maxHp: 36,
                armorClass: 18,
                dexterity: 2,
                constitution: 2,
                initiative: 4,
                perception: 1,
                weapons: [
                    { name: 'Battleaxe', isRanged: false, attackBonus: 5, damage: '1d8+5', attacks: 1 },
                    { name: 'Javelin', isRanged: true, attackBonus: 5, damage: '1d6+3', attacks: 1 }
                ],
                supplies: { ratPoison: 3 }
            },
            {
                key: 'dwarf-sg',
                name: 'Koshalek Opaleck',
                description: 'Dwarf Fighter 5',
                look: 'dwarfSg',
                isMercenary: true,
                row: 1,
                maxHp: 49,
                armorClass: 19,
                dexterity: 1,
                constitution: 2,
                initiative: 2,
                perception: 2,
                weapons: [
                    { name: 'Longsword', isRanged: false, attackBonus: 7, damage: '1d8+4', attacks: 2 },
                    { name: 'Javelin', isRanged: true, attackBonus: 7, damage: '1d6+4', attacks: 1 }
                ],
                supplies: { secondWind: 1, bomb: 3 }
            },
            {
                key: 'lovelas',
                name: 'Lovelas Legolas',
                description: 'Wood Elf Ranger 5',
                look: 'lovelas',
                isMercenary: true,
                row: 2,
                maxHp: 39,
                armorClass: 15,
                dexterity: 4,
                constitution: 1,
                initiative: 8,
                perception: 8,
                arcana: -1,
                weapons: [
                    { name: 'Hand crossbow', isRanged: true, attackBonus: 7, damage: '1d6+4', attacks: 1 },
                    { name: 'Shortsword', isRanged: false, attackBonus: 7, damage: '1d6+4', attacks: 2 }
                ],
                passives: ['produceFlame', 'shootsStalactites'],
                supplies: {}
            },
            {
                key: 'kuba',
                name: 'Kuba Rozpruwacz',
                description: 'Drow Rogue 5',
                look: 'kuba',
                isMercenary: true,
                row: 2,
                maxHp: 28,
                armorClass: 15,
                dexterity: 4,
                constitution: 0,
                initiative: 11,
                perception: 1,
                weapons: [
                    { name: 'Shortbow', isRanged: true, attackBonus: 7, damage: '1d6+4', attacks: 1 },
                    { name: 'Dagger', isRanged: false, attackBonus: 7, damage: '1d4+4', attacks: 2 }
                ],
                passives: ['ambush'],
                supplies: { invisibility: 3, assassinate: 2 }
            },
            {
                key: 'goblin-g',
                name: 'Gobelin Skavanger',
                description: 'Goblin Rogue 5',
                look: 'goblinG',
                isMercenary: true,
                row: 2,
                maxHp: 19,
                armorClass: 14,
                dexterity: 3,
                constitution: -1,
                initiative: 9,
                perception: 4,
                weapons: [
                    { name: 'Shortbow', isRanged: true, attackBonus: 6, damage: '1d6+3', attacks: 1 },
                    { name: 'Rapier', isRanged: false, attackBonus: 6, damage: '1d8+3', attacks: 1 }
                ],
                passives: ['sneakAttack', 'feastsOnCorpses'],
                supplies: {}
            },
            {
                key: 'durgin',
                name: 'Durgin',
                description: 'Dwarf Fighter 5',
                look: 'durgin',
                isMercenary: false,
                isBoss: true,
                row: 3,
                maxHp: 38,
                armorClass: 18,
                dexterity: 2,
                constitution: 1,
                initiative: 4,
                perception: 2,
                mining: 3,
                weapons: [
                    { name: 'Longbow', isRanged: true, attackBonus: 7, damage: '1d8+2', attacks: 2, armorClass: 16 },
                    { name: 'Pickaxe', isRanged: false, attackBonus: 6, damage: '1d6+3', attacks: 2 }
                ],
                supplies: { healingPotion: 6 }
            },
            {
                key: 'tolek',
                name: 'Tolek',
                description: 'Dwarf Ranger 3',
                look: 'tolek',
                isMercenary: false,
                row: 3,
                maxHp: 25,
                armorClass: 10,
                dexterity: -1,
                constitution: 0,
                initiative: -2,
                perception: -1,
                mining: -3,
                weapons: [
                    { name: 'Hand crossbow', isRanged: true, attackBonus: 1, damage: '1d6-1', attacks: 1 },
                    { name: 'Pickaxe', isRanged: false, attackBonus: 1, damage: '1d6-1', attacks: 1 }
                ],
                supplies: {}
            },
            {
                key: 'risen-ogre',
                name: 'Risen ogre',
                description: 'Undead servant',
                look: 'risenOgre',
                isMercenary: false,
                isServant: true,
                row: 1,
                maxHp: 59,
                armorClass: 11,
                dexterity: -1,
                constitution: 3,
                initiative: -2,
                weapons: [
                    { name: 'Greatclub', isRanged: false, attackBonus: 6, damage: '2d8+4', attacks: 1 }
                ],
                whirlwind: {
                    firstTurn: 1, everyTurns: 2, frontTargets: 2, secondRowTargets: 1,
                    weapon: { name: 'Club whirlwind', isRanged: false, attackBonus: 6, damage: '1d4+2', attacks: 1 }
                },
                supplies: {}
            }
        ];
    }

    create(key) {
        return new Hero(this.profiles.find(profile => profile.key === key));
    }

    createParty(mercenaryKeys) {
        return [...mercenaryKeys, 'durgin', 'tolek'].map(key => this.create(key));
    }
}
