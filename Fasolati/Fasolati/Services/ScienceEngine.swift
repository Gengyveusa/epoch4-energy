import Foundation

/// The observable oral signals a check-in can capture. These map to the
/// "look / smell / feel" tri-sensory model plus the questionnaire.
enum OralSignal: String, Codable, CaseIterable, Sendable {
    case gumRedness
    case gumBleeding
    case gumRecession
    case plaqueBiofilm
    case tongueCoating
    case halitosisVSC          // breath / volatile sulfur compounds (smell)
    case dryMouth              // xerostomia (feel)
    case toothSensitivity      // (feel)
    case tasteChange           // (feel)
    case cankerSores

    var label: String {
        switch self {
        case .gumRedness: return "Gum redness / inflammation"
        case .gumBleeding: return "Gum bleeding"
        case .gumRecession: return "Gum recession"
        case .plaqueBiofilm: return "Plaque / biofilm buildup"
        case .tongueCoating: return "Tongue coating"
        case .halitosisVSC: return "Breath odor (VSCs)"
        case .dryMouth: return "Dry mouth"
        case .toothSensitivity: return "Tooth sensitivity"
        case .tasteChange: return "Taste changes"
        case .cankerSores: return "Mouth sores"
        }
    }

    /// Which sense surfaces this signal, for the tri-sensory capture UI.
    var sense: Sense {
        switch self {
        case .gumRedness, .gumBleeding, .gumRecession, .plaqueBiofilm, .tongueCoating, .cankerSores:
            return .look
        case .halitosisVSC:
            return .smell
        case .dryMouth, .toothSensitivity, .tasteChange:
            return .feel
        }
    }

    enum Sense: String, Codable, Sendable {
        case look, smell, feel
    }
}

/// The body systems the oral-vascular-neural axis touches.
enum BodySystem: String, Codable, CaseIterable, Sendable {
    case cardiovascular
    case cognitive
    case inflammatoryImmune
    case metabolic
    case hormonal

    var label: String {
        switch self {
        case .cardiovascular: return "Cardiovascular"
        case .cognitive: return "Cognitive / Brain"
        case .inflammatoryImmune: return "Inflammatory / Immune"
        case .metabolic: return "Metabolic"
        case .hormonal: return "Hormonal"
        }
    }
}

/// A single edge in the knowledge graph: an oral signal that carries evidence
/// toward a body system, with a weight, plain-English rationale, and citation.
struct SignalSystemLink: Codable, Sendable {
    var signal: OralSignal
    var system: BodySystem
    var weight: Double            // 0...1 strength of the association
    var rationale: String
    var citation: String
}

/// A reading from one check-in: how strongly a signal was present (0...1).
struct SignalReading: Codable, Sendable {
    var signal: OralSignal
    var severity: Double          // 0 none ... 1 marked
}

/// The engine's per-system output.
struct SystemAssessment: Identifiable, Sendable {
    var system: BodySystem
    var score: Double             // 0...1 normalized attention level
    var rationales: [String]
    var citations: [String]
    var id: String { system.rawValue }

    enum Band: String, Sendable { case calm = "Looking calm", watch = "Worth watching", attention = "Worth a closer look" }

    var band: Band {
        switch score {
        case ..<0.25: return .calm
        case ..<0.55: return .watch
        default: return .attention
        }
    }
}

/// Rule-based grounding of oral signals into systemic attention levels.
/// Deliberately pure Foundation so it runs offline and is unit-testable
/// without Xcode. This is the "science backbone" the AI narrative is built on.
struct ScienceEngine {
    var links: [SignalSystemLink]

    /// Highest total weight any single system could accumulate — used to
    /// normalize scores into a comparable 0...1 range across systems.
    private var maxWeightPerSystem: [BodySystem: Double] {
        var totals: [BodySystem: Double] = [:]
        for link in links {
            totals[link.system, default: 0] += link.weight
        }
        return totals
    }

    func assess(_ readings: [SignalReading]) -> [SystemAssessment] {
        let severityBySignal = Dictionary(readings.map { ($0.signal, max(0, min(1, $0.severity))) },
                                          uniquingKeysWith: max)
        let normalizers = maxWeightPerSystem

        var scored: [BodySystem: (score: Double, rationales: [String], citations: [String])] = [:]

        for link in links {
            guard let severity = severityBySignal[link.signal], severity > 0 else { continue }
            let contribution = link.weight * severity
            var entry = scored[link.system] ?? (0, [], [])
            entry.score += contribution
            if severity >= 0.34 {
                entry.rationales.append(link.rationale)
                entry.citations.append(link.citation)
            }
            scored[link.system] = entry
        }

        return BodySystem.allCases.map { system in
            let entry = scored[system] ?? (0, [], [])
            let denom = normalizers[system] ?? 1
            let normalized = denom > 0 ? min(1, entry.score / denom) : 0
            return SystemAssessment(
                system: system,
                score: normalized,
                rationales: Array(NSOrderedSet(array: entry.rationales)) as? [String] ?? entry.rationales,
                citations: Array(NSOrderedSet(array: entry.citations)) as? [String] ?? entry.citations
            )
        }
        .sorted { $0.score > $1.score }
    }

    /// The bundled knowledge base. Associations are well-documented in the
    /// periodontal-systemic literature; wording is educational, not diagnostic.
    static let `default` = ScienceEngine(links: [
        // Cardiovascular
        .init(signal: .gumBleeding, system: .cardiovascular, weight: 0.9,
              rationale: "Bleeding gums signal periodontal inflammation, which is repeatedly associated with higher cardiovascular risk as oral bacteria and inflammatory mediators enter the bloodstream.",
              citation: "Sanz M, et al. Periodontitis and cardiovascular diseases. J Clin Periodontol. 2020."),
        .init(signal: .gumRedness, system: .cardiovascular, weight: 0.7,
              rationale: "Gum inflammation raises systemic inflammatory markers (e.g. CRP) linked to arterial health.",
              citation: "Tonetti MS, et al. Treatment of periodontitis and endothelial function. NEJM. 2007."),
        .init(signal: .plaqueBiofilm, system: .cardiovascular, weight: 0.5,
              rationale: "Dental biofilm harbors species implicated in atherosclerotic plaque.",
              citation: "Kozarov E, et al. Human atherosclerotic plaque contains oral pathogens. Arterioscler Thromb Vasc Biol. 2005."),

        // Cognitive / brain (the neural arm of the OVN axis)
        .init(signal: .gumRecession, system: .cognitive, weight: 0.7,
              rationale: "Advancing periodontitis has been associated with cognitive decline; P. gingivalis and its gingipains have been detected in Alzheimer's brain tissue.",
              citation: "Dominy SS, et al. P. gingivalis in Alzheimer's disease brains. Sci Adv. 2019."),
        .init(signal: .gumBleeding, system: .cognitive, weight: 0.6,
              rationale: "Chronic oral inflammation is one proposed contributor to neuroinflammatory pathways.",
              citation: "Kamer AR, et al. Periodontal inflammation and Alzheimer's. J Alzheimers Dis. 2008."),
        .init(signal: .halitosisVSC, system: .cognitive, weight: 0.3,
              rationale: "Volatile sulfur compounds reflect anaerobic bacterial load that can drive systemic inflammatory signaling.",
              citation: "Tonzetich J. Production of VSCs in the oral cavity. J Periodontol. 1977."),

        // Inflammatory / immune
        .init(signal: .gumRedness, system: .inflammatoryImmune, weight: 0.9,
              rationale: "Redness is the visible edge of a local immune response; sustained, it contributes to systemic inflammatory burden.",
              citation: "Hajishengallis G. Periodontitis: from microbial immune subversion to systemic inflammation. Nat Rev Immunol. 2015."),
        .init(signal: .cankerSores, system: .inflammatoryImmune, weight: 0.6,
              rationale: "Recurrent mouth ulcers can reflect immune dysregulation or nutritional deficiency.",
              citation: "Scully C, Porter S. Recurrent aphthous stomatitis. J Oral Pathol Med. 2008."),
        .init(signal: .tongueCoating, system: .inflammatoryImmune, weight: 0.4,
              rationale: "A heavy tongue coating reflects microbial and immune activity at a key oral surface.",
              citation: "Seerangaiyan K, et al. Tongue coating and oral malodor. J Breath Res. 2018."),

        // Metabolic (bidirectional with diabetes)
        .init(signal: .gumBleeding, system: .metabolic, weight: 0.8,
              rationale: "Periodontitis and diabetes are bidirectionally linked; gum inflammation can worsen glycemic control and vice versa.",
              citation: "Preshaw PM, et al. Periodontitis and diabetes: a two-way relationship. Diabetologia. 2012."),
        .init(signal: .dryMouth, system: .metabolic, weight: 0.6,
              rationale: "Persistent dry mouth can accompany elevated blood glucose and dehydration.",
              citation: "Lopez-Pintor RM, et al. Xerostomia in diabetes. J Diabetes Res. 2016."),
        .init(signal: .plaqueBiofilm, system: .metabolic, weight: 0.4,
              rationale: "Biofilm dysbiosis interacts with metabolic and inflammatory pathways.",
              citation: "Genco RJ, Borgnakke WS. Risk factors for periodontal disease. Periodontol 2000. 2013."),

        // Hormonal
        .init(signal: .gumRedness, system: .hormonal, weight: 0.6,
              rationale: "Gum tissue is sensitive to hormonal shifts (puberty, menstrual cycle, pregnancy, menopause), which can amplify inflammation.",
              citation: "Mariotti A. Sex steroid hormones and the periodontium. Ann Periodontol. 1994."),
        .init(signal: .gumBleeding, system: .hormonal, weight: 0.5,
              rationale: "Pregnancy gingivitis is a well-known hormone-driven increase in gum bleeding.",
              citation: "Figuero E, et al. Pregnancy and periodontal disease. J Clin Periodontol. 2013."),
        .init(signal: .dryMouth, system: .hormonal, weight: 0.4,
              rationale: "Salivary flow is influenced by hormonal changes, notably around menopause.",
              citation: "Agha-Hosseini F, et al. Menopause and oral dryness. Gerodontology. 2009."),
    ])
}
