class Epilogue {
    constructor(expedition) {
        this.expedition = expedition;
        this.composers = {
            goodOldDays: () => this.composeGoodOldDays(),
            baronDead: () => this.composeBaronDead(),
            nextTeam: () => this.composeNextTeam(),
            statues: () => this.composeStatues()
        };
    }

    compose(ending) {
        const { title, lines, turningLine = null, nextPicture = null } = this.composers[ending]();
        return { title, lines: lines.filter(line => line !== null), turningLine, nextPicture };
    }

    composeGoodOldDays() {
        const downfall = this.describeDownfall();
        return {
            title: 'The good old days',
            lines: [
                'The mine is open again. The old miners pay their debts in the tavern and go back to digging.',
                this.describeShares(),
                'At night, in the cave on the right, someone counts his gold.',
                'There are three rings on his paw. Red, green and blue.',
                ...downfall
            ],
            turningLine: downfall[0],
            nextPicture: 'bottle'
        };
    }

    composeBaronDead() {
        const restoration = 'It pays for stone, timber and masons. By autumn the castle on the hill stands again.';
        return {
            title: 'The Baron is dead',
            lines: [
                'The dragon lies still on his gold. Three rings shine on his paw: red, green and blue.',
                'The Baron never went away. His greed only gave him a better shape for guarding gold.',
                'Durgin knew it all along. That is where his orders came from.',
                `${this.countSurvivors()} his gold, every counted coin of it.`,
                restoration,
                this.describeHappiness()
            ],
            turningLine: restoration,
            nextPicture: 'castle'
        };
    }

    composeNextTeam() {
        const host = this.expedition.isDurginAlive() ? 'Durgin' : 'Someone';
        return {
            title: 'The next team',
            lines: [
                `${host} pins up a new notice in the tavern. "Brave people wanted. Easy work, good pay."`,
                this.describeReserves(),
                `Near the mine entrance, fresh skeletons stand in the dark. There are ${this.expedition.fallenCount()} of them.`
            ]
        };
    }

    composeStatues() {
        return {
            title: 'New statues',
            lines: [
                `The Deep shaft has ${this.expedition.livingHeroes().length} new statues. They look very surprised.`,
                this.describeReserves(),
                'The old miners say the Baron would have liked them. He always liked things that stay where he puts them.'
            ]
        };
    }

    countSurvivors() {
        const count = this.expedition.survivors().length;
        return count === 1 ? 'The only surviving mercenary takes over' : `The ${count} surviving mercenaries take over`;
    }

    describeShares() {
        const share = this.expedition.shareInCoppers();
        return `Each mercenary's share of the purse: ${this.formatCoins(share)}.`;
    }

    formatCoins(coppers) {
        const amounts = [
            [Math.floor(coppers / 100), 'gold'],
            [Math.floor(coppers / 10) % 10, 'silver'],
            [coppers % 10, 'copper']
        ];
        const parts = amounts.filter(([amount]) => amount > 0).map(([amount, coin]) => `${amount} ${coin}`);
        return parts.length > 0 ? parts.join(', ') : 'nothing at all';
    }

    describeReserves() {
        const names = this.expedition.reserves.map(hero => hero.name);
        return names.length > 0 ? `Still in the tavern, still eating: ${names.join(', ')}.` : null;
    }

    necromancer() {
        return this.expedition.survivors().find(hero => hero.isNecromancer) ?? null;
    }

    describeHappiness() {
        const necromancer = this.necromancer();
        return necromancer
            ? `${necromancer.name} is happy to stay: "I could never go back to the shrine. They would feel the aura of evil on me."`
            : null;
    }

    describeDownfall() {
        const necromancer = this.necromancer();
        if (!necromancer) return [];
        return [
            `${necromancer.name} went back to the paladins' shrine. They felt the evil on him and expelled him for what he did.`,
            'Now he drinks. The bottle in front of him is always half empty.'
        ];
    }
}
