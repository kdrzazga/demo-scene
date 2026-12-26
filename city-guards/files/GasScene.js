class GasScene extends StoryScene {
    constructor() {
        super('GasScene');
        this.floorTop = 230;
        this.guardPlaces = [450, 360, 270, 180];
        this.stepForward = 70;
        this.cloudsPerBreath = 9;
        this.taunts = [
            'You executed the wrong one, guards! Ha ha ha!',
            'Breathe deep! It smells of home!',
            'Still here? Zuza was cleverer than you!'
        ];
    }

    create() {
        this.prepareStory();
        this.chase = this.registry.get('chase');
        this.released = this.registry.get('caseFile').released;
        this.breaths = 0;
        this.enterSewer('gas');
        this.gas = this.add.container(0, 0).setDepth(20);
        this.playStory();
    }

    async playStory() {
        await this.changePlace('Deeper in the sewers.', () => this.placeEveryone());
        await Promise.all(this.actors.map((actor, index) => actor.walkTo(this.guardPlaces[index], 230)));
        await this.dialogue.say('Olaf', `There he is! Stand still, ${this.released.name}!`);
        await this.loseKobold();
        await this.dialogue.say('Jerzy', 'Does anyone else smell that?');
        await this.breatheGas();
        while (!this.chase.isExhausted() && await this.wantsToPressOn()) await this.pressOn();
        await this.turnBack();
        this.scene.start('AftermathScene');
    }

    placeEveryone() {
        this.kobold = this.addActor(`${this.released.key}Armed`, 1080, { metres: this.released.metres, isFacingLeft: true });
        this.actors = this.chase.guards.map((guard, index) => this.addActor(guard.look, -40 - index * 60));
        this.hpLabels = this.chase.guards.map((guard, index) => {
            const label = this.add.text(0, 8, '', this.styles.make(14, this.styles.pale)).setOrigin(0.5, 0);
            this.actors[index].body.add(label);
            return label;
        });
        this.showHp();
    }

    showHp() {
        this.chase.guards.forEach((guard, index) => this.hpLabels[index].setText(`HP ${guard.hp} / ${guard.maxHp}`));
    }

    async loseKobold() {
        this.soundBoard.play('laugh');
        await this.kobold.startle();
        await this.kobold.walkTo(1340, 420);
        this.kobold.body.setVisible(false);
    }

    async breatheGas() {
        this.breaths++;
        this.spreadGas();
        await this.wait(900);
        this.soundBoard.play('cough');
        this.chase.breatheGas().forEach(({ damage }, index) =>
            this.actors[index].exclaim(damage > 0 ? `-${damage}` : 'cough!', this.styles.green));
        this.showHp();
        await Promise.all(this.actors.map(actor => actor.nod()));
        await this.wait(500);
    }

    spreadGas() {
        for (let index = 0; index < this.cloudsPerBreath; index++) {
            const cloud = this.add.ellipse(1340, Phaser.Math.Between(270, 480), Phaser.Math.Between(220, 380),
                Phaser.Math.Between(90, 160), Phaser.Math.RND.pick([0x7a9a3e, 0x92b04a, 0x5f8038]), 0.17);
            this.gas.add(cloud);
            this.tweens.add({
                targets: cloud, x: Phaser.Math.Between(60, 1200), duration: Phaser.Math.Between(900, 1700), ease: 'Quad.easeOut',
                onComplete: () => this.tweens.add({
                    targets: cloud, y: '-=22', scaleX: 1.12, duration: Phaser.Math.Between(1500, 2600), yoyo: true, repeat: -1, ease: 'Sine.easeInOut'
                })
            });
        }
    }

    async wantsToPressOn() {
        const choice = await this.dialogue.choose('Gas! Everyone is choking.', [
            { key: 'back', label: 'Turn back' },
            { key: 'on', label: 'Press on (1d4 damage each)' }
        ]);
        return choice === 'on';
    }

    async pressOn() {
        const progress = Math.min(this.breaths, 4) * this.stepForward;
        await Promise.all(this.actors.map((actor, index) => actor.walkTo(this.guardPlaces[index] + progress, 110)));
        this.soundBoard.play('laugh');
        await this.dialogue.say('A voice in the dark', this.taunts[(this.breaths - 1) % this.taunts.length]);
        await this.breatheGas();
    }

    async turnBack() {
        await this.dialogue.say('Elandor', this.chase.isExhausted()
            ? 'I cannot... breathe... Back! Now!'
            : 'We will die here, and he will not. Back!');
        this.soundBoard.play('cough');
        await Promise.all(this.actors.map(actor => actor.walkTo(-80, 260)));
    }
}
