class DiceView {
    constructor(scene, x, y) {
        this.scene = scene;
        this.x = x;
        this.y = y;
        this.spinSteps = 8;
        this.spinDelay = 50;
        this.dieSpacing = 78;
        this.dieRadius = 34;
        this.styles = new TextStyles();
        this.parts = [];
        this.title = scene.add.text(x, y - 52, '', this.styles.make(15, this.styles.pale)).setOrigin(0.5).setDepth(800);
        this.verdict = scene.add.text(x, y + 56, '', this.styles.make(17, this.styles.white, {
            align: 'center', wordWrap: { width: 320 }, stroke: '#120c08', strokeThickness: 4
        })).setOrigin(0.5, 0.5).setDepth(800);
    }

    clear() {
        this.parts.forEach(part => part.destroy());
        this.parts = [];
        this.title.setText('');
        this.verdict.setText('');
    }

    async show({ title, rolls, natural, verdict, isGood, sides = 20 }, wait) {
        this.clear();
        this.title.setText(title);
        const dice = rolls.map((roll, index) => this.addDie(this.x + (index - (rolls.length - 1) / 2) * this.dieSpacing));
        for (let step = 0; step < this.spinSteps; step++) {
            dice.forEach(die => {
                die.label.setText(Phaser.Math.Between(1, sides));
                die.face.setAngle(step * 45);
            });
            await wait(this.spinDelay);
        }
        const chosenIndex = rolls.indexOf(natural);
        dice.forEach((die, index) => {
            die.face.setAngle(0);
            die.label.setText(rolls[index]);
            if (index !== chosenIndex) {
                die.face.setAlpha(0.35);
                die.label.setAlpha(0.35);
            }
        });
        this.verdict.setText(verdict).setColor(isGood ? this.styles.gold : this.styles.dim);
    }

    addDie(x) {
        const corners = Array.from({ length: 6 }, (_, corner) => {
            const angle = Phaser.Math.DegToRad(corner * 60 - 90);
            return [this.dieRadius * (Math.cos(Math.PI / 6) + Math.cos(angle)), this.dieRadius * (1 + Math.sin(angle))];
        }).flat();
        const face = this.scene.add.polygon(x, this.y, corners, 0x7a2f22).setStrokeStyle(2, 0xe8b64c).setDepth(800);
        const label = this.scene.add.text(x, this.y, '', this.styles.make(26, this.styles.white)).setOrigin(0.5).setDepth(801);
        this.parts.push(face, label);
        return { face, label };
    }
}
