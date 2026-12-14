class HealthBar {
    constructor(scene, x, y, width, combatant) {
        this.combatant = combatant;
        this.innerWidth = width - 4;
        const styles = new TextStyles();
        this.frame = scene.add.rectangle(x, y, width, 20, 0x0a0507).setStrokeStyle(1, 0xa57b35);
        this.fill = scene.add.rectangle(x - this.innerWidth / 2, y, this.innerWidth, 16, 0xa3202a).setOrigin(0, 0.5);
        this.text = scene.add.text(x, y, '', styles.make(13, '#ffffff')).setOrigin(0.5);
        this.refresh();
    }

    setHeight(height) {
        this.frame.setDisplaySize(this.frame.width, height);
        this.fill.setDisplaySize(this.fill.displayWidth, height - 4);
        this.text.setFontSize(height - 2);
        this.refresh();
    }

    refresh() {
        const share = this.combatant.hp / this.combatant.maxHp;
        this.fill.setScale(share, this.fill.scaleY).setVisible(share > 0);
        this.text.setText(`${this.combatant.hp} / ${this.combatant.maxHp} HP`);
    }
}
