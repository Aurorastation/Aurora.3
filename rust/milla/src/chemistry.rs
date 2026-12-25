//! Aurora XGM reactions. Amounts are moles followed by thermal energy in joules.
#[derive(Clone)]
pub struct Chemistry {
    pub fuels: Vec<usize>,
    pub oxidizers: Vec<usize>,
    pub co2: usize,
    pub flashpoint: f64,
    pub oxygen_ratio: f64,
    pub minimum_burn: f64,
}

pub fn capacity(heats: &[f64], mix: &[f64]) -> f64 {
    heats
        .iter()
        .zip(mix)
        .map(|(heat, moles)| heat * moles)
        .sum()
}

pub fn temperature(heats: &[f64], mix: &[f64]) -> f64 {
    let c = capacity(heats, mix);
    if c > 0.0 {
        mix[heats.len()] / c
    } else {
        2.725
    }
}

fn consume(mix: &mut [f64], species: &[usize], fraction: f64) {
    for &g in species {
        mix[g] *= 1.0 - fraction.clamp(0.0, 1.0);
    }
}

impl Chemistry {
    pub fn burn(
        &self,
        mix: &mut [f64],
        fraction: f64,
        energy: f64,
        volume: f64,
        tile: bool,
    ) -> f64 {
        let fuel: f64 = self.fuels.iter().map(|&i| mix[i]).sum();
        let oxidizer: f64 = self.oxidizers.iter().map(|&i| mix[i]).sum();
        if fuel * fraction < 0.005 || oxidizer * fraction < 0.1 {
            return 0.0;
        }
        let limit = fuel.min(oxidizer / self.oxygen_ratio);
        let energy_index = mix.len() - 1;
        let total: f64 = mix[..energy_index].iter().sum();
        let concentration = ((1.0 + self.oxygen_ratio) * limit / total).min(1.0);
        let strength = concentration * (2.0 - concentration)
            / (1.0 + 5.0 * (fuel / (fuel + oxidizer)).powi(2));
        let used = (strength * fuel * fraction)
            .max(0.30 * volume / 2500.0)
            .min(fraction * limit);
        if tile && used <= self.minimum_burn {
            return 0.0;
        }
        consume(mix, &self.fuels, used / fuel);
        let reacted = used * self.oxygen_ratio;
        consume(mix, &self.oxidizers, reacted / oxidizer);
        mix[self.co2] += reacted;
        mix[energy_index] += used * energy;
        strength
    }

    // A burning surface supplies its own fuel. Its oxygen and heat still belong to the gas solver.
    pub fn burn_surface(&self, mix: &mut [f64], demand: f64, energy: f64) -> f64 {
        let oxygen: f64 = self.oxidizers.iter().map(|&i| mix[i]).sum();
        if oxygen < 0.5 {
            return 0.0;
        }
        let used = demand.min(oxygen);
        consume(mix, &self.oxidizers, used / oxygen);
        mix[self.co2] += used;
        let last = mix.len() - 1;
        mix[last] += used * energy;
        used
    }
}
