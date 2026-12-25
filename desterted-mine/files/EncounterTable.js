class EncounterTable {
    constructor(dice) {
        this.dice = dice;
        this.bestiary = new Bestiary();
        this.lastEarlyChamber = 2;
        this.branches = {
            oldGallery: {
                name: 'Old gallery',
                shortestLength: 4,
                early: [
                    { groups: [{ key: 'skeleton', count: '1d2+2' }] }
                ],
                deep: [
                    { groups: [{ key: 'skeleton', count: '1d2+5' }] },
                    { groups: [{ key: 'kobold', count: 6 }] },
                    { groups: [{ key: 'bats', count: 2 }] },
                    { groups: [{ key: 'kobold', count: 3 }, { key: 'skeleton', count: 4 }] },
                    { groups: [{ key: 'kobold', count: 4 }, { key: 'bats', count: 1 }] }
                ],
                last: [
                    { groups: [{ key: 'skeleton', count: 5 }, { key: 'rats', count: 2 }], hasStalactite: true }
                ],
                fixed: {}
            },
            oreGallery: {
                name: 'Ore gallery',
                shortestLength: 5,
                early: [
                    { groups: [{ key: 'rats', count: 4 }] },
                    { groups: [{ key: 'lemure', count: 7 }] },
                    { groups: [{ key: 'insects', count: 3 }] },
                    { groups: [{ key: 'imp', count: 3 }, { key: 'kobold', count: 3 }, { key: 'skeleton', count: 1 }] },
                    { groups: [{ key: 'lemure', count: 4 }, { key: 'rats', count: 2 }] }
                ],
                deep: [
                    { groups: [{ key: 'imp', count: 6 }] },
                    { groups: [{ key: 'quippers', count: 3 }], isFlooded: true },
                    { groups: [{ key: 'imp', count: 4 }, { key: 'lemure', count: 3 }] }
                ],
                last: [
                    { groups: [{ key: 'imp', count: 7 }], hasStalactite: true }
                ],
                fixed: {
                    3: { groups: [{ key: 'ogre', count: 1 }, { key: 'kobold', count: 3 }], isOgreLair: true }
                }
            },
            deepShaft: {
                name: 'Deep shaft',
                ratsInEvery: 2,
                ratsCount: '1d2',
                shortestLength: 9,
                early: [
                    { groups: [{ key: 'imp', count: 6 }] },
                    { groups: [{ key: 'flameskull', count: 2 }] },
                    { groups: [{ key: 'imp', count: 4 }, { key: 'kobold', count: 3 }, { key: 'skeleton', count: 1 }] },
                    { groups: [{ key: 'flameskull', count: 1 }, { key: 'skeleton', count: 6 }] }
                ],
                deep: [
                    { groups: [{ key: 'basilisk', count: 1 }, { key: 'imp', count: 3 }] },
                    { groups: [{ key: 'troll', count: 1 }, { key: 'imp', count: 3 }] }
                ],
                last: [
                    { groups: [{ key: 'chimera', count: 1 }] }
                ],
                fixed: {}
            }
        };
    }

    branchKeys() {
        return Object.keys(this.branches);
    }

    nameOf(branchKey) {
        return this.branches[branchKey].name;
    }

    rollLength(branchKey) {
        return this.branches[branchKey].shortestLength - 1 + this.dice.roll(2);
    }

    isFixed(branchKey, chamberNumber) {
        return chamberNumber in this.branches[branchKey].fixed;
    }

    populate(branchKey, chamber) {
        const branch = this.branches[branchKey];
        const encounter = branch.fixed[chamber.number] ?? this.dice.pick(branch[this.depthOf(chamber)]);
        chamber.isFlooded = Boolean(encounter.isFlooded);
        chamber.isOgreLair = Boolean(encounter.isOgreLair);
        chamber.hasStalactite = Boolean(encounter.hasStalactite);
        chamber.monsters = encounter.groups
            .flatMap(group => this.bestiary.createGroup(group.key, this.rollCount(group.count)));
    }

    addRats(branchKey, chamber) {
        const { ratsInEvery, ratsCount } = this.branches[branchKey];
        if (!ratsInEvery || chamber.number % ratsInEvery !== 0) return;
        chamber.monsters.push(...this.bestiary.createGroup('rats', ratsCount));
    }

    rollCount(count) {
        return typeof count === 'number' ? count : this.dice.rollFormula(count);
    }

    depthOf(chamber) {
        if (chamber.isLast) return 'last';
        return chamber.number <= this.lastEarlyChamber ? 'early' : 'deep';
    }
}
