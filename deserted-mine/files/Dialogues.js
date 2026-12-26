class Dialogues {
    constructor() {
        this.speakers = {
            durgin: { name: 'Durgin', look: 'durgin' },
            tolek: { name: 'Tolek', look: 'tolek' },
            baron: { name: 'Red dragon', look: 'baron' },
            miner: { name: 'Old miner', look: 'oldMiner' },
            innkeeper: { name: 'Innkeeper', look: 'innkeeper' },
            notice: { name: 'The notice', look: 'notice' }
        };
        this.notice = [
            { speaker: 'notice', text: 'BRAVE PEOPLE WANTED. An old mine has to be cleared of monsters. Good pay. Ask for Durgin.' }
        ];
        this.deal = [
            { speaker: 'durgin', text: 'The mine has been shut since the Baron vanished. My men want to dig again, like in the good old days.' },
            { speaker: 'durgin', text: 'There are monsters in it now. You clear all three branches, I pay 18 gold.' },
            { speaker: 'tolek', text: 'Durgin and me go with you. In the last row.' },
            { speaker: 'durgin', text: 'Four of you go in. The other three wait here and eat. I pay for the food.' }
        ];
        this.departure = [
            { speaker: 'durgin', text: 'Through the castle ruins, then down the slope. And in the mine you go where I say.' },
            { speaker: 'innkeeper', text: 'Three more portions, then? I will need more plates.' }
        ];
        this.rumours = [
            [
                { speaker: 'miner', text: 'The Baron? He wore three rings on his right hand. A red ruby, a green emerald and a blue sapphire.' },
                { speaker: 'miner', text: 'Never took them off. Not even to wash.' }
            ],
            [
                { speaker: 'miner', text: 'He counted his gold every night, and every night it was too little. That greed was his undoing.' },
                { speaker: 'miner', text: 'One morning he was gone, and all the gold with him.' }
            ],
            [
                { speaker: 'miner', text: 'I have been drinking on credit since the mine closed. Forty years.' },
                { speaker: 'innkeeper', text: 'Forty-one.' }
            ],
            [
                { speaker: 'innkeeper', text: 'Durgin pays for all of you, in gold, up front. His mine has been closed for forty-one years. I do not ask.' }
            ]
        ];
        this.prices = [
            { speaker: 'innkeeper', text: 'Beer is 1 gold, bread 2 silver, meat 3 gold, scrambled eggs 2 gold.' },
            { speaker: 'innkeeper', text: 'You have a few coppers? You may smell the bread.' }
        ];
        this.reserveVisits = [
            [{ speaker: 'innkeeper', text: 'Someone died already? Pity. The others are on their second dinner.' }],
            [{ speaker: 'innkeeper', text: 'Back again? I have borrowed plates from the next village.' }],
            [{ speaker: 'innkeeper', text: 'We are out of plates, eggs and chairs. Take someone, please.' }]
        ];
        this.vialOffer = [
            { speaker: 'durgin', text: 'All three branches. I did not think you would do it.' },
            { speaker: 'durgin', text: 'One more thing. Those red vials. I will give you everything I have for them. Every coin.' },
            { speaker: 'tolek', text: 'The boss wants his blood back.' },
            { speaker: 'durgin', needs: 'tolek', text: 'He means me. I am the boss. It is for my knees.' }
        ];
        this.saleAccepted = [
            { speaker: 'durgin', text: 'A wise choice. Now go home, and do not look back.' }
        ];
        this.saleRefused = [
            { speaker: 'durgin', text: 'Then you get half, and be glad of it. Keep away from that cave. I am watching you.' }
        ];
        this.noVials = [
            { speaker: 'durgin', text: 'All three branches. And you found nothing red in there? No little bottles?' },
            { speaker: 'durgin', text: 'Good. Very good. Here is your pay, 18 gold. Goodbye.' }
        ];
        this.tolekPays = [
            { speaker: 'tolek', text: 'Durgin is dead, so I have his purse. He said to pay you. Is 18 a lot?' }
        ];
        this.objections = [
            [
                { speaker: 'durgin', text: 'That one? An old store room. Shovels, mostly.' },
                { speaker: 'durgin', text: 'And the ceiling is about to fall in. The mine is this way.' }
            ],
            [
                { speaker: 'durgin', text: 'We had a deal, and the deal is the mine. Not store rooms.' },
                { speaker: 'durgin', text: 'Please. I have men waiting to dig again. Do it for them.' }
            ],
            [
                { speaker: 'durgin', text: 'One more step towards that cave and nobody gets paid.' },
                { speaker: 'tolek', text: 'The boss doesn\'t like visitors.' },
                { speaker: 'durgin', needs: 'tolek', text: 'I am the boss, Tolek. Be quiet.' },
                { speaker: 'durgin', text: 'My hand is on my bow. Think about that.' }
            ]
        ];
        this.tolekAlone = [
            { speaker: 'tolek', text: 'Durgin said nobody goes in there. He said it a lot.' }
        ];
        this.betrayal = [
            { speaker: 'baron', text: 'Who let them in? Every coin here is counted. Every one is mine.' },
            { speaker: 'durgin', text: 'I tried to stop them, my lord. I told them it was a store room.' },
            { speaker: 'tolek', text: 'Good day, boss. These are the visitors.' },
            { speaker: 'durgin', text: 'You should have stayed in the mine.' },
            { speaker: 'durgin', needs: 'tolek', text: 'Tolek, stay where you are. We have their backs.' }
        ];
    }

    allLines(script) {
        return this.linesFor(script, Object.keys(this.speakers));
    }

    linesFor(script, presentKeys) {
        return script
            .filter(line => presentKeys.includes(line.speaker) && (!line.needs || presentKeys.includes(line.needs)))
            .map(line => ({ ...this.speakers[line.speaker], text: line.text }));
    }
}
