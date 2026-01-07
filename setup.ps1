# Funded Edge - Project Setup Script
# Run this in PowerShell to create all necessary files and folders.

$projectDir = "funded-edge"
New-Item -ItemType Directory -Force -Path $projectDir | Out-Null
Set-Location $projectDir

# Create Directories
New-Item -ItemType Directory -Force -Path "public/css" | Out-Null
New-Item -ItemType Directory -Force -Path "views" | Out-Null

# 1. package.json
$packageJson = @'
{
  "name": "funded-edge",
  "version": "1.0.0",
  "description": "Funded Edge Prop Firm Dashboard",
  "main": "server.js",
  "scripts": {
    "start": "node server.js",
    "dev": "nodemon server.js"
  },
  "dependencies": {
    "axios": "^1.6.0",
    "dotenv": "^16.3.1",
    "ejs": "^3.1.9",
    "express": "^4.18.2",
    "express-session": "^1.17.3"
  }
}
'@
Set-Content -Path "package.json" -Value $packageJson

# 2. .env
$envFile = @'
WHOP_CLIENT_ID=your_client_id_here
WHOP_CLIENT_SECRET=your_client_secret_here
WHOP_REDIRECT_URI=http://localhost:3000/auth/callback
WHOP_PLAN_IDS=plan_12345,plan_67890
SESSION_SECRET=change_this_to_a_random_string
PORT=3000
'@
Set-Content -Path ".env" -Value $envFile

# 3. .gitignore
$gitIgnore = @'
node_modules
.env
.DS_Store
'@
Set-Content -Path ".gitignore" -Value $gitIgnore

# 4. server.js
$serverJs = @'
require('dotenv').config();
const express = require('express');
const session = require('express-session');
const axios = require('axios');
const path = require('path');

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.set('view engine', 'ejs');
app.use(express.static('public'));
app.use(express.json());
app.use(express.urlencoded({ extended: true }));
app.use(session({
    secret: process.env.SESSION_SECRET || 'secret',
    resave: false,
    saveUninitialized: true
}));

// Whop Config
const WHOP_CLIENT_ID = process.env.WHOP_CLIENT_ID;
const WHOP_CLIENT_SECRET = process.env.WHOP_CLIENT_SECRET;
const WHOP_REDIRECT_URI = process.env.WHOP_REDIRECT_URI;
const PLAN_IDS = process.env.WHOP_PLAN_IDS ? process.env.WHOP_PLAN_IDS.split(',') : [];

// Routes
app.get('/', (req, res) => {
    if (req.session.user) {
        return res.redirect('/dashboard');
    }
    res.render('index');
});

app.get('/auth/login', (req, res) => {
    const authUrl = `https://whop.com/oauth?client_id=${WHOP_CLIENT_ID}&redirect_uri=${WHOP_REDIRECT_URI}`;
    res.redirect(authUrl);
});

app.get('/auth/callback', async (req, res) => {
    const { code } = req.query;
    if (!code) return res.status(400).send('No code provided');

    try {
        const tokenResponse = await axios.post('https://api.whop.com/api/v2/oauth/token', {
            code,
            client_id: WHOP_CLIENT_ID,
            client_secret: WHOP_CLIENT_SECRET,
            redirect_uri: WHOP_REDIRECT_URI,
            grant_type: 'authorization_code'
        });

        const accessToken = tokenResponse.data.access_token;
        const userResponse = await axios.get('https://api.whop.com/api/v2/me', {
            headers: { Authorization: `Bearer ${accessToken}` }
        });

        const userData = userResponse.data;
        const userPlans = userData.access_passes || []; 
        const hasAccess = userPlans.some(plan => PLAN_IDS.includes(plan.id));

        if (hasAccess) {
            req.session.user = {
                id: userData.id,
                username: userData.username,
                avatar_url: userData.profile_pic_url,
                tradingStats: { balance: 100000, equity: 100000, drawdown: 0 }
            };
            res.redirect('/dashboard');
        } else {
            res.redirect('/purchase');
        }
    } catch (error) {
        console.error('OAuth Error:', error.message);
        res.status(500).send('Authentication successful but failed to verify pass.');
    }
});

app.get('/dashboard', (req, res) => {
    if (!req.session.user) return res.redirect('/');
    res.render('dashboard', { user: req.session.user });
});

app.get('/purchase', (req, res) => {
    res.render('purchase');
});

app.get('/logout', (req, res) => {
    req.session.destroy();
    res.redirect('/');
});

app.post('/api/payout', (req, res) => {
    if (!req.session.user) return res.status(401).json({ error: 'Unauthorized' });
    const amount = parseFloat(req.body.amount);
    if (isNaN(amount) || amount <= 0) return res.status(400).json({ error: 'Invalid amount' });

    req.session.user.tradingStats.balance -= amount;
    req.session.user.tradingStats.equity -= amount;
    
    res.json({ 
        success: true, 
        newBalance: req.session.user.tradingStats.balance,
        newEquity: req.session.user.tradingStats.equity
    });
});

app.listen(PORT, () => {
    console.log(`Server running on http://localhost:${PORT}`);
});
'@
Set-Content -Path "server.js" -Value $serverJs

# 5. public/css/style.css
$cssContent = @'
:root {
    --bg-color: #121212; --panel-color: #1e1e1e; --accent-color: #00e676;
    --text-color: #ffffff; --text-muted: #a0a0a0; --border-color: #333333;
    --font-family: 'Inter', sans-serif;
}
* { box-sizing: border-box; margin: 0; padding: 0; }
body { background-color: var(--bg-color); color: var(--text-color); font-family: var(--font-family); line-height: 1.6; }
a { text-decoration: none; color: inherit; }
.container { max-width: 1200px; margin: 0 auto; padding: 0 20px; }
.btn { background-color: var(--accent-color); color: #000; padding: 12px 24px; border-radius: 8px; font-weight: 600; border: none; cursor: pointer; }
.btn:hover { background-color: #00c853; }
.card { background-color: var(--panel-color); border-radius: 12px; padding: 24px; border: 1px solid var(--border-color); }
.landing-page { height: 100vh; display: flex; flex-direction: column; justify-content: center; align-items: center; text-align: center; }
.landing-title { font-size: 3.5rem; font-weight: 800; margin-bottom: 2rem; }
.landing-title span { color: var(--accent-color); }
.dashboard-layout { display: flex; min-height: 100vh; }
.sidebar { width: 250px; background-color: var(--panel-color); padding: 20px; border-right: 1px solid var(--border-color); display: flex; flex-direction: column; }
.logo { font-size: 1.5rem; font-weight: 700; color: var(--accent-color); margin-bottom: 40px; }
.nav-item { padding: 12px 16px; color: var(--text-muted); border-radius: 8px; margin-bottom: 8px; display: block; }
.nav-item:hover, .nav-item.active { background-color: rgba(0, 230, 118, 0.1); color: var(--accent-color); }
.main-content { flex: 1; padding: 40px; }
.stats-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(250px, 1fr)); gap: 20px; margin-bottom: 40px; }
.stat-value { font-size: 2rem; font-weight: 700; }
.form-control { width: 100%; background-color: var(--bg-color); border: 1px solid var(--border-color); padding: 12px; border-radius: 8px; color: var(--text-color); margin-bottom: 20px;}
.purchase-page { height: 100vh; display: flex; align-items: center; justify-content: center; }
@media (max-width: 768px) { .dashboard-layout { flex-direction: column; } .sidebar { width: 100%; flex-direction: row; overflow-x: auto; padding: 10px; } }
'@
Set-Content -Path "public/css/style.css" -Value $cssContent

# 6. views/index.ejs
$indexEjs = @'
<!DOCTYPE html><html lang="en"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1.0"><title>Funded Edge</title><link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;600;700;800&display=swap" rel="stylesheet"><link rel="stylesheet" href="/css/style.css"></head><body>
<div class="landing-page"><div class="container"><h1 class="landing-title">Master the Markets.<br><span>Get Funded.</span></h1><p style="color: grey; margin-bottom: 3rem;">Join the elite prop firm designed for professional traders.</p><a href="/auth/login" class="btn">Login with Whop</a></div></div></body></html>
'@
Set-Content -Path "views/index.ejs" -Value $indexEjs

# 7. views/dashboard.ejs
$dashEjs = @'
<!DOCTYPE html><html lang="en"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1.0"><title>Dashboard</title><link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;600;700&display=swap" rel="stylesheet"><link rel="stylesheet" href="/css/style.css"></head><body>
<div class="dashboard-layout"><aside class="sidebar"><div class="logo">Funded Edge</div><nav><a href="#" class="nav-item active">Overview</a><a href="#" class="nav-item">Trade History</a><a href="/logout" class="nav-item" style="color: #ff5252; margin-top: auto;">Logout</a></nav></aside>
<main class="main-content"><header style="margin-bottom: 40px;"><h2>Welcome, <%= user.username %></h2></header>
<div class="stats-grid"><div class="card"><h3>Balance</h3><div class="stat-value" id="balance">$<%= user.tradingStats.balance %></div></div><div class="card"><h3>Equity</h3><div class="stat-value" id="equity">$<%= user.tradingStats.equity %></div></div></div>
<div class="card" style="max-width: 500px;"><h3>Request Payout</h3><form id="payoutForm"><label>Amount</label><input type="number" id="amount" class="form-control" placeholder="5000"><button type="submit" class="btn">Request</button><div id="msg" style="margin-top:10px;"></div></form></div></main></div>
<script>document.getElementById('payoutForm').addEventListener('submit',async(e)=>{e.preventDefault();const amt=document.getElementById('amount').value;try{const res=await fetch('/api/payout',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({amount:amt})});const data=await res.json();if(data.success){document.getElementById('balance').innerText='$'+data.newBalance;document.getElementById('equity').innerText='$'+data.newEquity;document.getElementById('msg').innerText='Success!';}else{document.getElementById('msg').innerText='Error';}}catch(e){console.error(e);}});</script></body></html>
'@
Set-Content -Path "views/dashboard.ejs" -Value $dashEjs

# 8. views/purchase.ejs
$purchEjs = @'
<!DOCTYPE html><html lang="en"><head><meta title="Access Denied"><link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;600&display=swap" rel="stylesheet"><link rel="stylesheet" href="/css/style.css"></head><body>
<div class="purchase-page"><div class="card" style="text-align: center;"><h1 style="margin-bottom: 1rem;">Early Access Only</h1><p style="margin-bottom: 2rem; color: grey;">You need a pass to view this.</p><a href="https://whop.com/" target="_blank" class="btn">Purchase Access</a><br><br><a href="/logout">Logout</a></div></div></body></html>
'@
Set-Content -Path "views/purchase.ejs" -Value $purchEjs

Write-Host "Project 'funded-edge' created successfully!"
Write-Host "1. cd funded-edge"
Write-Host "2. npm install"
Write-Host "3. Edit .env with your keys"
Write-Host "4. node server.js"
