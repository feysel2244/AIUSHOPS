import { Link, useLocation } from "react-router-dom"

interface Section {
  heading: string
  badge?: string
  text?: string
  paragraphs?: string[]
  bullets?: string[]
  callout?: {
    type?: "info" | "warning" | "success" | "neutral"
    title?: string
    text: string
  }
}

interface Pillar {
  icon: string
  title: string
  description: string
}

interface PageData {
  title: string
  badge: string
  lastUpdated?: string
  intro: string
  pillars?: Pillar[]
  sections: Section[]
}

const TABS = [
  { label: "About", path: "/about" },
  { label: "How It Works", path: "/how-it-works" },
  { label: "Resources", path: "/resources" },
  { label: "Terms of Use", path: "/terms" },
  { label: "Privacy Policy", path: "/privacy" },
  { label: "Contact", path: "/contact" },
]

const CONTACT_PEOPLE = [
  {
    name: "Feysel Anwar Surur",
    role: "Lead Developer & Co-Founder",
    email: "feyselanwar2244@gmail.com",
    linkedin: "https://www.linkedin.com/in/feysel-anwar-a536a7335/",
  },
  {
    name: "Naeem Abbas",
    role: "Co-Founder & Product Design",
    email: "nayeemabbas313@gmail.com",
    linkedin:
      "https://www.linkedin.com/in/naeemabbas313?utm_source=share&utm_campaign=share_via&utm_content=profile&utm_medium=ios_app",
  },
  {
    name: "Ali Ibtisam",
    role: "Co-Founder & Platform Operations",
    email: "aliibtisam1001@gmail.com",
    linkedin: "https://www.linkedin.com/in/aliibtisam1001",
  },
]

const CONTENT: Record<string, PageData> = {
  "/about": {
    badge: "Campus Social Business",
    lastUpdated: "Est. 2026 • Albukhary International University",
    title: "About AIU Market",
    intro:
      "AIU Market is the official, student-led digital marketplace engineered exclusively for the Albukhary International University (AIU) community in Alor Setar, Kedah, Malaysia. Created by AIU students, the platform empowers campus entrepreneurs, fosters circular sustainability, and simplifies everyday university life through secure, localized peer-to-peer commerce.",
    pillars: [
      {
        icon: "🎓",
        title: "100% AIU Verified",
        description:
          "Access is restricted strictly to authenticated @student.aiu.edu.my university accounts, creating an accountable and trusted campus environment.",
      },
      {
        icon: "♻️",
        title: "Circular Economy",
        description:
          "Promoting reuse of textbooks, electronics, dorm appliances, and student gear to reduce campus waste and cut carbon footprint.",
      },
      {
        icon: "💼",
        title: "Student Entrepreneurship",
        description:
          "Empowering student bakers, freelance designers, barbers, tutors, and sellers with a dedicated digital storefront and order management.",
      },
      {
        icon: "🤝",
        title: "Safe Campus Handover",
        description:
          "Convenient and secure meetups at familiar campus landmarks (Library, Student Center, Cafeteria, Residential Blocks) with transparent P2P payments.",
      },
    ],
    sections: [
      {
        heading: "Our Origin & Purpose",
        paragraphs: [
          "Before AIU Market, campus buying and selling happened through cluttered WhatsApp groups, transient Telegram channels, and word of mouth. Important listings were quickly lost under incoming messages, prices lacked transparency, search was impossible, and transactions were difficult to coordinate.",
          "AIU Market was created to solve these challenges by providing a centralized, beautifully organized, and secure digital marketplace. Every student has equal access to discover what peers are offering, launch their own student shop, or find essential services right within the campus perimeter.",
        ],
      },
      {
        heading: "Empowering Student Businesses & Services",
        paragraphs: [
          "AIU Market is uniquely designed for both physical items and freelance campus services. We recognize that our diverse international student body is rich with creative skills and entrepreneurial drive.",
        ],
        bullets: [
          "Pre-Loved Goods: Textbooks, lecture materials, laptops, chargers, room decorations, cycling gear, and pre-owned clothing.",
          "Student-Run Services: Academic tutoring, graphic design, document proofreading, photography, haircut & styling, laundry assistance, and device troubleshooting.",
          "Quick Sell Listings: Fast-track, instant listings for students moving out, graduating, or offering urgent flash discounts.",
        ],
      },
      {
        heading: "Aligned with Albukhary Core Values & 3 Zeroes",
        paragraphs: [
          "Albukhary International University was founded on the philosophy of Social Business and the '3 Zeroes' vision championed by Nobel Peace Prize Laureate Professor Muhammad Yunus: Zero Poverty, Zero Unemployment, and Zero Net Carbon Emissions.",
          "AIU Market puts these ideals into direct practice by fostering self-employment, encouraging student enterprise, and championing a circular economy where durable goods are shared and reused rather than discarded into local landfills.",
        ],
      },
      {
        heading: "Campus Safety & Security by Design",
        paragraphs: [
          "Security and trust are central to AIU Market. Every buyer and seller is verified through their official university student email. We enforce database-level access controls, strict Row-Level Security (RLS), anti-tampering triggers on orders, and protected storage for payment receipts.",
          "Transactions are conducted peer-to-peer via transparent DuitNow QR, bank transfer, or cash on physical pickup, giving both parties complete clarity and control over their exchanges.",
        ],
      },
      {
        heading: "Community Standards & Student Responsibility",
        paragraphs: [
          "AIU Market is a student-powered community platform. While the system provides storefront tools, search filters, and verification protocols, the spirit of the marketplace depends on the integrity, honesty, and punctuality of each student.",
          "We encourage open communication, truthful listing descriptions, fair pricing, and mutual respect among students representing over 50 nations across the AIU campus.",
        ],
      },
    ],
  },

  "/terms": {
    badge: "Legal & Community Standards",
    lastUpdated: "Effective Date: November 2026 (Version 2.4)",
    title: "Terms of Use",
    intro:
      "These Terms of Use ('Terms') govern your access to and use of AIU Market ('the Platform', 'we', 'our'), a student-operated digital commerce platform for the Albukhary International University (AIU) community. By creating an account, opening a seller shop, listing items or services, or placing an order, you agree to comply with and be bound by these Terms.",
    sections: [
      {
        heading: "1. Eligibility & University Account Requirement",
        paragraphs: [
          "AIU Market is exclusively accessible to currently enrolled students, faculty, and authorized campus staff of Albukhary International University. To ensure community safety, all accounts must be registered using a valid and verified @student.aiu.edu.my email address.",
          "You are permitted only one personal account. Account sharing, creating dummy or secondary accounts, or impersonating other students or university personnel is strictly prohibited and constitutes grounds for immediate account suspension and referral to the university administration.",
        ],
      },
      {
        heading: "2. Nature of the Platform (Peer-to-Peer Venue Facilitator)",
        paragraphs: [
          "AIU Market functions as a technology facilitator and venue that enables student buyers and sellers to discover, negotiate, and coordinate transactions on campus. AIU Market is not a bank, escrow service, credit institution, retailer, or manufacturer.",
          "All contracts of sale, service engagements, and handover arrangements are formed directly between the student buyer and student seller. AIU Market does not take custody of products, inspect pre-loved goods, or guarantee the performance of student services.",
        ],
      },
      {
        heading: "3. Seller Responsibilities & Storefront Standards",
        paragraphs: [
          "Sellers operating shops or publishing Quick Sell listings must adhere to high standards of honesty, fairness, and transparency.",
        ],
        bullets: [
          "Accurate Descriptions: Listings must accurately describe the condition (Brand New, Like New, Good, Fair), specifications, and flaws of the item. Using deceptive stock images to conceal defects is prohibited.",
          "Currency & Transparent Pricing: All prices must be quoted in Malaysian Ringgit (MYR). Adding arbitrary surcharges, unexpected delivery fees, or demanding offline markups upon physical meetup is prohibited.",
          "Punctual Fulfillment: Sellers must review orders promptly, communicate with buyers respectfully, and fulfill accepted orders within reasonable timeframes.",
          "Accurate Payment Credentials: Sellers must ensure their displayed DuitNow QR code or Malaysian bank account numbers are accurate and belong to the registered student seller.",
        ],
      },
      {
        heading: "4. Buyer Responsibilities & Order Commitments",
        paragraphs: [
          "Buyers must act in good faith when browsing, ordering, or booking services on AIU Market.",
        ],
        bullets: [
          "Genuine Intent: Submitting an order or booking a service constitutes a binding commitment to purchase. Placing fraudulent orders or holding reservations without intent to complete the transaction is strictly prohibited.",
          "Campus Handover: Buyers agree to meet the seller at the agreed campus location (e.g. AIU Library, Student Center, Dining Hall, Hostel Blocks) at the scheduled time.",
          "Payment Honesty: For orders using digital payment (DuitNow QR or online bank transfer), buyers must upload a genuine, unaltered bank transfer slip. Submitting falsified, edited, or reused payment receipts constitutes fraud and leads to immediate account termination.",
        ],
      },
      {
        heading: "5. Payments, DuitNow QR & Verification Protocol",
        paragraphs: [
          "Payments on AIU Market are made peer-to-peer directly between student accounts via DuitNow QR, Malaysian online banking, Touch 'n Go eWallet, or cash on physical handover.",
          "Seller Verification Mandate: For digital payments, sellers are strictly instructed to verify that funds have actually cleared in their own banking or e-wallet account before handing over goods or completing a service. The buyer's uploaded payment proof on the platform serves as an evidentiary record, not an automated banking settlement.",
          "Platform Contributions: Moderate shop commission contributions or promotion fees may apply to certain seller tiers to help support server hosting and platform maintenance.",
        ],
      },
      {
        heading: "6. Strictly Prohibited Goods, Services & Conduct",
        paragraphs: [
          "To preserve a safe, halal, ethical, and university-compliant environment, the following goods, services, and activities are strictly banned from AIU Market:",
        ],
        bullets: [
          "Alcoholic beverages, tobacco products, vape devices, e-cigarettes, liquids, and related paraphernalia.",
          "Academic dishonesty services: contract cheating, assignment ghostwriting, thesis writing, selling exam papers or solution manuals, or taking tests on behalf of others.",
          "Weapons, knives, firearms, replica weapons, explosives, fireworks, or hazardous chemical substances.",
          "Prescription medication, controlled drugs, unlicensed supplements, or illegal pharmaceuticals.",
          "Stolen property, pirated digital software, counterfeit branded goods, or cracked media licenses.",
          "Sexually explicit, pornographic, vulgar, or obscene materials or services.",
          "Financial pyramid schemes, unauthorized money lending, gambling, or speculative token schemes.",
          "Any activity or listing that violates Malaysian Federal Law or the Albukhary International University Student Disciplinary Rules & Code of Conduct.",
        ],
        callout: {
          type: "warning",
          title: "Zero-Tolerance Policy",
          text: "Violating prohibited items rules results in instant listing removal, account termination, and potential reporting to AIU Student Affairs Department (SAD) and Campus Security.",
        },
      },
      {
        heading: "7. Reviews, Ratings & Anti-Manipulation",
        paragraphs: [
          "Reviews and ratings allow fellow students to evaluate seller reliability and product quality. Reviews must be truthful, constructive, and based on genuine completed transactions.",
          "The following activities are strictly prohibited: review extortion (threatening negative reviews for discounts), posting fabricated reviews from alternate accounts, or using abusive or defamatory language. Platform administrators reserve the right to audit and remove malicious reviews.",
        ],
      },
      {
        heading: "8. Intellectual Property & User Content License",
        paragraphs: [
          "Users retain ownership of photos, listing descriptions, and shop logos they upload. By publishing content on AIU Market, you grant the platform a non-exclusive, royalty-free license to display, resize, and format that content for operational purposes.",
          "The AIU Market brand, software source code, database architecture, UI layouts, and graphics are the intellectual property of the platform creators and are protected under applicable copyright laws.",
        ],
      },
      {
        heading: "9. Dispute Resolution & Campus Disciplinary Escalation",
        paragraphs: [
          "If a dispute arises regarding an order (such as non-delivery, damaged goods, or incorrect specifications), buyers and sellers must first attempt to resolve the matter directly through respectful communication.",
          "If direct communication fails, either party may submit a dispute ticket to platform administrators including order codes, chat screenshots, and payment slips. Platform administrators may investigate records, issue formal warnings, temporarily suspend shops, or ban accounts.",
          "In severe cases involving financial fraud, theft, threats, or prohibited contraband, platform administrators reserve the right to deliver a complete audit dossier to the AIU Student Affairs Department (SAD) and Campus Security.",
        ],
      },
      {
        heading: "10. Disclaimers, Limitation of Liability & Amendments",
        paragraphs: [
          "AIU Market is provided on an 'as-is' and 'as-available' basis. While we endeavor to maintain uptime and security, we make no express warranties regarding uninterrupted operation or error-free functionality.",
          "To the maximum extent permitted by Malaysian law, AIU Market administrators, developers, and Albukhary International University shall not be liable for any direct, indirect, incidental, or consequential losses resulting from peer-to-peer transactions or platform downtime.",
          "We reserve the right to update these Terms of Use at our discretion. Notice of substantial revisions will be provided via platform notifications. Continued use of the platform after updates signifies acceptance of the amended Terms.",
        ],
      },
    ],
  },

  "/privacy": {
    badge: "Privacy & Personal Data Protection",
    lastUpdated: "Effective Date: November 2026 (Version 2.4)",
    title: "Privacy Policy",
    intro:
      "AIU Market ('the Platform', 'we', 'our') is deeply committed to protecting the privacy, confidentiality, and security of personal data entrusted to us by Albukhary International University students and campus members. This Privacy Policy details our data collection, processing, storage, and security standards in adherence with the Malaysian Personal Data Protection Act 2010 (PDPA) and university data stewardship principles.",
    sections: [
      {
        heading: "1. Information We Collect",
        paragraphs: [
          "To provide a reliable campus marketplace, we collect and process the following categories of personal information:",
        ],
        bullets: [
          "Profile & Identity Data: Full legal name, official student email (@student.aiu.edu.my), school/department, academic year of study, WhatsApp contact number, and profile avatar image.",
          "Storefront & Listing Data: Shop name, description, category, product/service listings, pricing, item condition, inventory status, and uploaded photographs.",
          "Order & Transaction Records: Unique order identifiers, ordered items/services, delivery notes, preferred campus pickup location, timestamps, and order progression states.",
          "Payment Information: Seller-provided bank name, account holder name, account number, or uploaded DuitNow QR image. Buyer-uploaded payment proof transfer receipts or bank slips.",
          "Technical & Diagnostic Data: User authentication tokens, IP addresses, browser user-agent, device metadata, audit logs, and web push notification subscription endpoints.",
        ],
      },
      {
        heading: "2. Purpose and Legal Basis of Processing",
        paragraphs: [
          "Your data is collected and processed strictly for legitimate campus marketplace operations:",
        ],
        bullets: [
          "Student Authentication: Verifying active enrollment at AIU and restricting platform access exclusively to the university community.",
          "Order Processing & Coordination: Facilitating seamless handovers, notifying sellers of new orders, and allowing buyers to track fulfillment status.",
          "Storefront Display: Presenting active shops, listings, and service portfolios to student shoppers.",
          "Platform Security & Fraud Prevention: Verifying buyer payment claims, investigating reported transactions, preventing account takeovers, and enforcing platform safety rules.",
          "Real-Time Notifications: Delivering in-app alerts and web push notifications regarding order progress, shop approvals, and critical platform updates.",
          "System Integrity: Monitoring database performance, preventing malicious attacks, and debugging software errors.",
        ],
      },
      {
        heading: "3. Public Visibility vs. Confidential Information",
        paragraphs: [
          "We maintain strict data segregation to balance marketplace transparency with personal privacy:",
        ],
        bullets: [
          "Public to Authenticated Students: Your display name, profile avatar, academic department/year, shop information, published listings, and public reviews. Your WhatsApp number is shared with transaction counterparts to facilitate campus meetup coordination.",
          "Private to Transaction Counterparts & Admins: Order delivery notes, specific meeting arrangements, and buyer-submitted payment transfer slips (accessible only to the buyer who submitted it, the receiving seller, and authorized platform admins).",
          "Strictly Confidential & Encrypted: Passwords (hashed using industry-standard bcrypt encryption, never visible to developers or administrators), authentication session tokens, and push subscription private keys.",
        ],
      },
      {
        heading: "4. Technical Security & Database Safeguards",
        paragraphs: [
          "We implement multi-layered security engineering to safeguard student information:",
        ],
        bullets: [
          "PostgreSQL Row-Level Security (RLS): Granular RLS policies guard every database table, ensuring users can only read or modify data they are explicitly authorized to access.",
          "Database-Level Domain Triggers: Automated database triggers enforce that only valid @student.aiu.edu.my email domains can register, preventing unauthorized external access.",
          "Anti-Tampering Database Triggers: Administrative privileges, payment states, and commission rates are locked down with server-side database triggers that silently reject client-side manipulation.",
          "Storage Bucket Isolation: Uploaded payment receipts and private documents are stored in protected cloud storage buckets with access controls rather than public directory browsing.",
          "Cloud Infrastructure: Database and authentication are powered by Supabase on enterprise-grade AWS infrastructure, with media served via secure Cloudinary CDNs.",
        ],
      },
      {
        heading: "5. No Commercial Sale or Third-Party Data Monetization",
        paragraphs: [
          "AIU Market is a student social business project. We never sell, rent, monetize, or trade student personal data to commercial advertisers, marketing agencies, or external data brokers.",
          "We do not host third-party behavioral ad trackers, pixel beacons, or invasive analytics scripts on the platform.",
        ],
      },
      {
        heading: "6. Data Disclosures Under Legal & Disciplinary Mandate",
        paragraphs: [
          "Personal data and transaction logs are disclosed to external parties only under strict, exceptional circumstances:",
        ],
        bullets: [
          "To Albukhary International University Administration or the Student Affairs Department (SAD) upon official written request regarding formal student disciplinary investigations.",
          "When required by Malaysian law, a court order, or official law enforcement authorities (e.g. Royal Malaysia Police).",
          "When necessary to prevent imminent physical harm, investigate serious fraud, or protect campus safety.",
        ],
      },
      {
        heading: "7. Data Retention & Account Deletion Rights",
        paragraphs: [
          "Active Accounts: Profile and shop information remain active as long as you maintain your account and are enrolled at AIU.",
          "Listing Removal: Sellers can edit, hide, or permanently delete listings at any time through the Seller Dashboard.",
          "Account Deletion & Anonymization: Students who graduate or wish to leave the platform can request complete account deletion via Support. Upon confirmation, profile records and active listings are purged. Historical transaction logs and payment slips may be retained in an anonymized archive for financial reconciliation and dispute auditing.",
        ],
      },
      {
        heading: "8. Your Rights Under Malaysian PDPA",
        paragraphs: [
          "Under the Malaysian Personal Data Protection Act 2010 (PDPA), you retain the following statutory rights:",
        ],
        bullets: [
          "The right to access and inspect the personal data we hold about you.",
          "The right to rectify, update, or correct inaccurate or incomplete personal information via your Account page.",
          "The right to withdraw consent for non-essential communications and browser push notifications.",
          "The right to lodge questions, complaints, or inquiries regarding data handling directly with the platform privacy lead.",
        ],
      },
      {
        heading: "9. Cookies & Local Storage",
        paragraphs: [
          "AIU Market uses local storage and essential session cookies strictly for authentication session tokens, theme preferences (light/dark mode), and cart persistence. We do not use third-party tracking cookies or cross-site analytics cookies.",
        ],
      },
      {
        heading: "10. Contact Information & Privacy Enquiries",
        paragraphs: [
          "If you have questions, feedback, or data privacy requests regarding this Privacy Policy, please contact our Platform Privacy Lead:",
        ],
        bullets: [
          "Email: feyselanwar2244@gmail.com / aliibtisam1001@gmail.com",
          "Address: Albukhary International University, Jalan Sharifah Rodziah, 05400 Alor Setar, Kedah, Malaysia.",
        ],
      },
    ],
  },

  "/how-it-works": {
    badge: "Step-by-Step Guide",
    title: "How It Works",
    intro:
      "AIU Market connects students through a simple, secure campus marketplace workflow designed specifically for life at Albukhary International University.",
    sections: [
      {
        heading: "1. Discover & Browse",
        paragraphs: [
          "Browse approved student shops, products, and services across various campus categories. Use the search bar, category filters, or Quick Sell section to find exactly what you need.",
        ],
      },
      {
        heading: "2. Order Products or Request Services",
        paragraphs: [
          "Add physical products to your cart with preferred pickup notes. For student services (such as tutoring, design, or haircutting), specify your preferred appointment date, time, and custom requirements.",
        ],
      },
      {
        heading: "3. Direct Peer-to-Peer Payment",
        paragraphs: [
          "For digital pay-now orders, scan the seller's DuitNow QR code or transfer to their bank account, then upload your transaction receipt image to complete checkout. For pay-on-pickup orders, inspect the item first and pay the seller directly upon physical meeting.",
        ],
      },
      {
        heading: "4. Seller Confirmation & Campus Handover",
        paragraphs: [
          "Sellers receive instant notifications, verify incoming payments, and coordinate meeting times at convenient campus locations such as the AIU Library, Student Center, or Dining Hall.",
        ],
      },
      {
        heading: "5. Honest Review & Rating",
        paragraphs: [
          "After completing your transaction, leave a constructive star rating and review to guide fellow students and build trust across our campus community.",
        ],
      },
    ],
  },

  "/resources": {
    badge: "Help & Best Practices",
    title: "Resources & Guidelines",
    intro:
      "Helpful safety tips, operational guidelines, and best practices for buyers and sellers using AIU Market.",
    sections: [
      {
        heading: "Buyer Safety Checklist",
        bullets: [
          "Inspect listing photos, descriptions, and seller ratings before placing an order.",
          "Always meet in well-lit, public campus locations such as the Student Center or Library lobby.",
          "Keep transaction receipts and order codes until your item or service is fully received.",
          "Report any suspicious requests, off-platform payment demands, or misleading listings to marketplace support.",
        ],
      },
      {
        heading: "Seller Success Guide",
        bullets: [
          "Take clear, natural-light photos of your items from multiple angles.",
          "Disclose all item conditions, wear-and-tear, or expiration dates honestly.",
          "Keep your DuitNow QR code and Malaysian banking details accurate and up-to-date.",
          "Check your bank or e-wallet account to verify funds have arrived before handing over merchandise.",
          "Respond to orders and inquiries promptly to maintain a high shop rating.",
        ],
      },
      {
        heading: "Payment Proof Guidelines",
        paragraphs: [
          "For pay-now orders, AIU Market records the buyer's uploaded transfer slip so sellers can cross-reference the transaction reference number and exact timestamp in their banking app. Remember: a receipt upload is an evidence submission—sellers must always check their personal banking app to ensure funds have cleared.",
        ],
      },
      {
        heading: "Reporting Issues & Platform Support",
        paragraphs: [
          "If you encounter delayed orders, disputed transactions, suspicious accounts, or technical bugs, contact the AIU Market student team via the Contact page. Please provide your order code and relevant screenshots for expedited assistance.",
        ],
      },
    ],
  },

  "/contact": {
    badge: "Student Support Team",
    title: "Contact Us",
    intro:
      "Need assistance with an order, shop application, listing, or platform question? The AIU Market student team is here to support you.",
    sections: [
      {
        heading: "How to Reach Support",
        paragraphs: [
          "When contacting support regarding an order or shop issue, please include your registered student email, shop name, or order code. This enables our team to inspect database logs and resolve your query faster.",
        ],
      },
      {
        heading: "Order & Payment Inquiries",
        paragraphs: [
          "For ordinary order coordination or pickup timing, contact the seller directly through their provided WhatsApp link. If a payment dispute or unfulfilled order requires platform intervention, contact us with the order code and transfer slip.",
        ],
      },
      {
        heading: "Campus Community Standards",
        paragraphs: [
          "AIU Market maintains strict standards against fraud, harassment, unauthorized resale, and prohibited items. Reports are handled with utmost confidentiality and resolved swiftly.",
        ],
      },
    ],
  },
}

export default function SupportPage() {
  const { pathname } = useLocation()
  const page = CONTENT[pathname] ?? CONTENT["/about"]

  return (
    <div className="max-w-4xl mx-auto px-4 py-8 md:py-14">
      {/* Tab Navigation */}
      <nav
        aria-label="Support and Legal Navigation"
        className="flex items-center gap-1.5 sm:gap-2 overflow-x-auto pb-3 mb-6 sm:mb-8 border-b border-stone-200"
      >
        {TABS.map((tab) => {
          const isActive = pathname === tab.path
          return (
            <Link
              key={tab.path}
              to={tab.path}
              className={`px-3.5 py-1.5 rounded-xl text-xs sm:text-sm font-medium whitespace-nowrap transition-all ${
                isActive
                  ? "bg-[#1C3270] text-white shadow-sm font-semibold"
                  : "bg-stone-100 text-stone-600 hover:text-stone-900 hover:bg-stone-200"
              }`}
            >
              {tab.label}
            </Link>
          )
        })}
      </nav>

      {/* Main Content Card */}
      <div className="bg-white rounded-2xl border border-stone-200/80 shadow-xs p-6 md:p-10">
        <div className="max-w-3xl">
          {/* Badge & Last Updated */}
          <div className="flex flex-wrap items-center gap-2 mb-3">
            <span className="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold uppercase tracking-wider bg-[#1C3270]/10 text-[#1C3270]">
              {page.badge}
            </span>
            {page.lastUpdated && (
              <span className="text-xs text-stone-500 font-medium">
                • {page.lastUpdated}
              </span>
            )}
          </div>

          {/* Page Title */}
          <h1
            className="text-3xl md:text-4xl font-bold text-stone-900 mb-4 tracking-tight"
            style={{ fontFamily: "Lora, serif" }}
          >
            {page.title}
          </h1>

          {/* Intro */}
          <p className="text-stone-600 text-base md:text-lg leading-relaxed mb-8">
            {page.intro}
          </p>

          {/* Optional Pillars (for About page) */}
          {page.pillars && page.pillars.length > 0 && (
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 mb-10">
              {page.pillars.map((pillar) => (
                <div
                  key={pillar.title}
                  className="bg-stone-50 border border-stone-200/80 rounded-xl p-5 hover:border-[#1C3270]/40 transition-colors"
                >
                  <div className="w-10 h-10 rounded-lg bg-[#1C3270]/10 flex items-center justify-center text-xl mb-3">
                    {pillar.icon}
                  </div>
                  <h2
                    className="font-bold text-stone-900 text-base mb-1.5"
                    style={{ fontFamily: "Lora, serif" }}
                  >
                    {pillar.title}
                  </h2>
                  <p className="text-xs sm:text-sm text-stone-600 leading-relaxed">
                    {pillar.description}
                  </p>
                </div>
              ))}
            </div>
          )}

          {/* Contact People (for Contact page) */}
          {pathname === "/contact" && (
            <div className="mb-10">
              <h2
                className="text-lg font-bold text-stone-900 mb-4"
                style={{ fontFamily: "Lora, serif" }}
              >
                Platform Founders & Support Leads
              </h2>
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
                {CONTACT_PEOPLE.map((person) => (
                  <div
                    key={person.email}
                    className="bg-stone-50 border border-stone-200/80 rounded-xl p-5 flex flex-col justify-between"
                  >
                    <div>
                      <h3
                        className="text-base font-bold text-stone-900 mb-1"
                        style={{ fontFamily: "Lora, serif" }}
                      >
                        {person.name}
                      </h3>
                      <p className="text-xs text-[#1C3270] font-medium mb-3">
                        {person.role}
                      </p>
                    </div>

                    <div className="space-y-2 pt-2 border-t border-stone-200/60">
                      <a
                        href={`mailto:${person.email}`}
                        className="flex items-center gap-1.5 text-xs text-stone-600 hover:text-[#1C3270] transition-colors"
                      >
                        <span className="flex-shrink-0">✉</span>
                        <span className="break-all">{person.email}</span>
                      </a>

                      <a
                        href={person.linkedin}
                        target="_blank"
                        rel="noopener noreferrer"
                        className="inline-flex items-center gap-1.5 text-xs font-semibold text-[#1C3270] hover:underline"
                      >
                        <span className="inline-flex items-center justify-center w-4 h-4 rounded-xs bg-[#1C3270] text-white text-[10px] font-bold">
                          in
                        </span>
                        LinkedIn Profile
                      </a>
                    </div>
                  </div>
                ))}
              </div>
            </div>
          )}

          {/* Sections List */}
          <div className="space-y-8 divide-y divide-stone-100">
            {page.sections.map((section, idx) => (
              <section key={section.heading} className={idx > 0 ? "pt-7" : ""}>
                <div className="flex items-center gap-2 mb-2.5">
                  <h2
                    className="text-lg md:text-xl font-bold text-stone-900"
                    style={{ fontFamily: "Lora, serif" }}
                  >
                    {section.heading}
                  </h2>
                  {section.badge && (
                    <span className="text-[10px] font-semibold px-2 py-0.5 rounded-full bg-stone-100 text-stone-600">
                      {section.badge}
                    </span>
                  )}
                </div>

                {section.text && (
                  <p className="text-sm text-stone-600 leading-relaxed mb-3">
                    {section.text}
                  </p>
                )}

                {section.paragraphs &&
                  section.paragraphs.map((para, pIdx) => (
                    <p
                      key={pIdx}
                      className="text-sm text-stone-600 leading-relaxed mb-3"
                    >
                      {para}
                    </p>
                  ))}

                {section.bullets && (
                  <ul className="space-y-2 my-3 pl-5 list-disc text-sm text-stone-600 leading-relaxed">
                    {section.bullets.map((bullet, bIdx) => (
                      <li key={bIdx} className="pl-1">
                        {bullet}
                      </li>
                    ))}
                  </ul>
                )}

                {section.callout && (
                  <div
                    className={`mt-4 p-4 rounded-xl text-xs sm:text-sm border leading-relaxed ${
                      section.callout.type === "warning"
                        ? "bg-amber-50 border-amber-200 text-amber-900"
                        : section.callout.type === "success"
                          ? "bg-emerald-50 border-emerald-200 text-emerald-900"
                          : "bg-blue-50 border-blue-200 text-blue-900"
                    }`}
                  >
                    {section.callout.title && (
                      <p className="font-bold mb-1 flex items-center gap-1.5">
                        {section.callout.title}
                      </p>
                    )}
                    <p>{section.callout.text}</p>
                  </div>
                )}
              </section>
            ))}
          </div>

          {/* Creators Card on About Page */}
          {pathname === "/about" && (
            <div className="mt-12 pt-8 border-t border-stone-200">
              <h2
                className="text-xl font-bold text-stone-900 mb-2"
                style={{ fontFamily: "Lora, serif" }}
              >
                Meet the Creators
              </h2>
              <p className="text-sm text-stone-600 mb-6">
                AIU Market was conceptualized, built, and launched by students
                of Albukhary International University with a passion for
                technology, social entrepreneurship, and community impact.
              </p>
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
                {CONTACT_PEOPLE.map((person) => (
                  <div
                    key={person.email}
                    className="bg-stone-50 border border-stone-200/80 rounded-xl p-4.5"
                  >
                    <h3
                      className="text-sm font-bold text-stone-900 mb-0.5"
                      style={{ fontFamily: "Lora, serif" }}
                    >
                      {person.name}
                    </h3>
                    <p className="text-xs text-[#1C3270] font-medium mb-3">
                      {person.role}
                    </p>
                    <a
                      href={person.linkedin}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="inline-flex items-center gap-1.5 text-xs font-semibold text-[#1C3270] hover:underline"
                    >
                      <span className="inline-flex items-center justify-center w-4 h-4 rounded-xs bg-[#1C3270] text-white text-[10px] font-bold">
                        in
                      </span>
                      LinkedIn
                    </a>
                  </div>
                ))}
              </div>
            </div>
          )}

          {/* Bottom Navigation Link */}
          <div className="mt-10 pt-6 border-t border-stone-200 flex flex-wrap items-center justify-between gap-4">
            <Link
              to="/"
              className="inline-flex items-center gap-1.5 text-sm font-semibold text-[#1C3270] hover:underline"
            >
              ← Back to Marketplace
            </Link>

            <div className="flex items-center gap-4 text-xs text-stone-500">
              <Link
                to="/about"
                className="hover:text-stone-900 transition-colors"
              >
                About
              </Link>
              <span>•</span>
              <Link
                to="/terms"
                className="hover:text-stone-900 transition-colors"
              >
                Terms
              </Link>
              <span>•</span>
              <Link
                to="/privacy"
                className="hover:text-stone-900 transition-colors"
              >
                Privacy
              </Link>
              <span>•</span>
              <Link
                to="/contact"
                className="hover:text-stone-900 transition-colors"
              >
                Contact
              </Link>
            </div>
          </div>
        </div>
      </div>
    </div>
  )
}
