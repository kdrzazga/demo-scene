class CardMarket {
    constructor(cards, random = Math.random) {
        this.random = random;
        this.faceUpCount = 3;
        this.drawPile = this.shuffle(cards);
        this.discardPile = [];
        this.faceUp = this.drawOffer();
    }

    shuffle(cards) {
        const shuffled = [...cards];
        for (let last = shuffled.length - 1; last > 0; last--) {
            const chosen = Math.floor(this.random() * (last + 1));
            [shuffled[last], shuffled[chosen]] = [shuffled[chosen], shuffled[last]];
        }
        return shuffled;
    }

    draw() {
        if (this.drawPile.length === 0) {
            this.drawPile = this.shuffle(this.discardPile);
            this.discardPile = [];
        }
        return this.drawPile.pop();
    }

    drawOffer() {
        return Array.from({ length: this.faceUpCount }, () => this.draw());
    }

    swapOffer() {
        const oldOffer = this.faceUp;
        this.faceUp = this.drawOffer();
        oldOffer.forEach(card => this.discard(card));
    }

    discard(card) {
        this.discardPile.push(card);
    }

    replace(card) {
        this.faceUp[this.faceUp.indexOf(card)] = this.draw();
    }
}
