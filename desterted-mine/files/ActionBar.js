class ActionBar {
    constructor(scene, x, y) {
        this.scene = scene;
        this.x = x;
        this.y = y;
        this.buttonWidth = 238;
        this.buttonHeight = 32;
        this.gap = 6;
        this.columns = 2;
        this.buttons = [];
        const styles = new TextStyles();
        this.prompt = scene.add.text(x, y, '', styles.make(16, styles.gold));
    }

    show(prompt, choices) {
        this.clear();
        this.prompt.setText(prompt);
        this.buttons = choices.map((choice, index) => {
            const column = index % this.columns;
            const row = Math.floor(index / this.columns);
            const x = this.x + this.buttonWidth / 2 + column * (this.buttonWidth + this.gap);
            const y = this.y + 44 + row * (this.buttonHeight + this.gap);
            return new Button(this.scene, x, y, this.buttonWidth, this.buttonHeight, choice.label, choice.onClick)
                .setHighlighted(Boolean(choice.isSelected));
        });
    }

    clear() {
        this.prompt.setText('');
        this.buttons.forEach(button => button.destroy());
        this.buttons = [];
    }
}
