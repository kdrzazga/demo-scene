class DialogueBox {
    constructor(scene, top) {
        const styles = new TextStyles();
        this.scene = scene;
        this.top = top;
        this.left = 60;
        this.letterDelay = 18;
        this.lettersPerSyllable = 3;
        this.voices = new Voices();
        this.widestButton = 370;
        this.rowWidth = 1160;
        this.buttonGap = 14;
        this.mostInRow = 4;
        this.rowHeight = 46;
        this.buttonHeight = 38;
        this.buttons = [];
        this.onAdvance = null;
        scene.add.rectangle(0, top, 1280, 720 - top, 0x111614).setOrigin(0).setStrokeStyle(2, 0x5a4630).setDepth(600);
        this.speaker = scene.add.text(this.left, top + 20, '', styles.make(20, styles.gold)).setDepth(601);
        this.words = scene.add.text(this.left, top + 52, '', styles.make(20, styles.white, {
            wordWrap: { width: 1160 }, lineSpacing: 6
        })).setDepth(601);
        this.hint = scene.add.text(1220, 696, 'click to continue', styles.make(13, styles.dim)).setOrigin(1, 1).setDepth(601).setVisible(false);
        scene.input.on('pointerdown', (pointer, objectsOver) => {
            if (objectsOver.length === 0) this.advance();
        });
        scene.input.keyboard.on('keydown-SPACE', () => this.advance());
    }

    advance() {
        const callback = this.onAdvance;
        this.onAdvance = null;
        if (callback) callback();
    }

    waitForClick() {
        this.hint.setVisible(true);
        return new Promise(resolve => {
            this.onAdvance = () => {
                this.hint.setVisible(false);
                resolve();
            };
        });
    }

    async say(speaker, text) {
        this.speaker.setText(speaker);
        await this.typeOut(text, this.voices.pitchOf(speaker));
        await this.waitForClick();
        this.clear();
    }

    typeOut(text, pitch) {
        return new Promise(resolve => {
            let shown = 0;
            const finish = () => {
                typing.remove();
                this.onAdvance = null;
                this.words.setText(text);
                resolve();
            };
            const typing = this.scene.time.addEvent({
                delay: this.letterDelay, loop: true, callback: () => {
                    shown++;
                    this.words.setText(text.slice(0, shown));
                    if (pitch && shown % this.lettersPerSyllable === 0) this.scene.soundBoard.speak(pitch);
                    if (shown >= text.length) finish();
                }
            });
            this.onAdvance = finish;
        });
    }

    choose(prompt, options) {
        this.speaker.setText(prompt);
        const inRow = options.length > this.mostInRow ? 3 : options.length;
        const buttonWidth = Math.min(this.widestButton, (this.rowWidth + this.buttonGap) / inRow - this.buttonGap);
        return new Promise(resolve => {
            this.buttons = options.map(({ key, label }, index) => {
                const x = this.left + buttonWidth / 2 + index % inRow * (buttonWidth + this.buttonGap);
                const y = this.top + 86 + Math.floor(index / inRow) * this.rowHeight;
                const button = new Button(this.scene, x, y, buttonWidth, this.buttonHeight, label, () => {
                    this.clear();
                    resolve(key);
                });
                button.background.setDepth(602);
                button.text.setDepth(603);
                return button;
            });
        });
    }

    clear() {
        this.speaker.setText('');
        this.words.setText('');
        this.buttons.forEach(button => button.destroy());
        this.buttons = [];
    }
}
