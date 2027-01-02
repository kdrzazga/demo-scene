class GalleryScene extends Phaser.Scene {
    constructor() {
        super('GalleryScene');
        this.characters = new CharacterCatalog();
        this.chips = new ChipCatalog();
        this.portraitWidth = 208;
        this.portraitHeight = 260;
        this.chipSize = 92;
    }

    preload() {
        this.characters.preload(this);
        this.chips.preload(this);
    }

    create() {
        const hunterRow = [...this.chips.hunterChips, ...this.chips.weaponChips, this.chips.hunterBack];
        const vampireRow = [...this.chips.vampireChips, this.chips.vampireBack];
        this.showRow(this.characters.everyone(), 154, 212, this.portraitWidth, this.portraitHeight, '20px');
        this.showRow(hunterRow, 396, 105, this.chipSize, this.chipSize, '15px');
        this.showRow(vampireRow, 540, 112, this.chipSize, this.chipSize, '15px');
    }

    showRow(items, y, spacing, width, height, fontSize) {
        const firstX = this.scale.width / 2 - (items.length - 1) * spacing / 2;
        const labelStyle = { fontFamily: 'Georgia, serif', fontSize: fontSize, color: '#e2bf74' };
        items.forEach((item, index) => {
            const x = firstX + index * spacing;
            this.add.image(x, y, item.key).setDisplaySize(width, height);
            this.add.text(x, y + height / 2 + 6, item.name, labelStyle).setOrigin(0.5, 0);
        });
    }
}
