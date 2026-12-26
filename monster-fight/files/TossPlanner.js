class TossPlanner {
    constructor(faces) {
        this.faces = faces;
        this.tables = new Map();
    }

    tableFor(diceCount) {
        if (!this.tables.has(diceCount)) {
            this.tables.set(diceCount, this.buildTable(diceCount));
        }
        return this.tables.get(diceCount);
    }

    buildTable(diceCount) {
        const states = [];
        const addStates = (counts, left) => {
            if (counts.length === this.faces.length) {
                states.push({ counts, faceCounts: this.toFaceCounts(counts), total: diceCount - left });
                return;
            }
            for (let count = 0; count <= left; count++) {
                addStates([...counts, count], left - count);
            }
        };
        addStates([], diceCount);
        states.sort((left, right) => left.total - right.total);
        const indexes = new Map(states.map(({ counts }, index) => [counts.join(), index]));
        const neighbours = change => Int32Array.from(states.flatMap(({ counts }, index) => this.faces.map((_, face) => {
            const changed = [...counts];
            changed[face] += change;
            return indexes.get(changed.join()) ?? index;
        })));
        const firstFull = states.findIndex(({ total }) => total === diceCount);
        return { states, indexes, firstFull, withMore: neighbours(1), withLess: neighbours(-1) };
    }

    plan(diceCount, retosses, worthOf) {
        const table = this.tableFor(diceCount);
        const { states, firstFull } = table;
        let finalWorths = new Float64Array(states.length);
        for (let index = firstFull; index < states.length; index++) {
            finalWorths[index] = worthOf(states[index].faceCounts);
        }
        const stages = [];
        for (let retoss = 0; retoss < retosses; retoss++) {
            const averages = this.averageOverTosses(table, finalWorths);
            const { bestWorths, bestKeeps } = this.chooseKeeps(table, averages);
            stages.push(bestKeeps);
            finalWorths = bestWorths;
        }
        return { table, stages, expectedWorth: this.averageOverTosses(table, finalWorths)[0] };
    }

    averageOverTosses({ firstFull, withMore }, finalWorths) {
        const averages = new Float64Array(finalWorths);
        const faceCount = this.faces.length;
        for (let index = firstFull - 1; index >= 0; index--) {
            let sum = 0;
            for (let face = 0; face < faceCount; face++) {
                sum += averages[withMore[index * faceCount + face]];
            }
            averages[index] = sum / faceCount;
        }
        return averages;
    }

    chooseKeeps({ states, withLess }, averages) {
        const bestWorths = new Float64Array(averages);
        const faceCount = this.faces.length;
        const bestKeeps = new Int32Array(states.length);
        for (let index = 0; index < states.length; index++) {
            bestKeeps[index] = index;
            for (let face = 0; face < faceCount; face++) {
                const smaller = withLess[index * faceCount + face];
                if (bestWorths[smaller] > bestWorths[index]) {
                    bestWorths[index] = bestWorths[smaller];
                    bestKeeps[index] = bestKeeps[smaller];
                }
            }
        }
        return { bestWorths, bestKeeps };
    }

    keptCounts({ table, stages }, retossesLeft, faceCounts) {
        const key = this.faces.map(face => faceCounts[face]).join();
        const keptIndex = stages[retossesLeft - 1][table.indexes.get(key)];
        return { ...table.states[keptIndex].faceCounts };
    }

    toFaceCounts(counts) {
        return Object.fromEntries(this.faces.map((face, index) => [face, counts[index]]));
    }
}
