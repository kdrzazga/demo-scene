class HelpButton {
    constructor(scene, x, y) {
        const styles = new TextStyles();
        const circle = scene.add.circle(x, y, 15, 0x4b1a20).setStrokeStyle(2, 0xa57b35).setDepth(20);
        scene.add.text(x, y, '?', { ...styles.make(20, styles.gold), fontStyle: 'bold' }).setOrigin(0.5).setDepth(21);
        circle.setInteractive({ useHandCursor: true });
        circle.on('pointerover', () => circle.setFillStyle(0x7a2730));
        circle.on('pointerout', () => circle.setFillStyle(0x4b1a20));
        circle.on('pointerup', () => window.open('help.html', '_blank'));
    }
}
