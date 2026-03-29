#!/bin/bash
#  Update and install Apache
yum update -y
yum install -y httpd
systemctl start httpd
systemctl enable httpd

# Create dbuser with password for bastion access
# Create user
useradd -m -s /bin/bash webuser

# Set password
echo "webuser:${web_user_password}" | chpasswd

# Ensure SSH allows password authentication
sed -i 's/^#PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
sed -i 's/^PasswordAuthentication no/PasswordAuthentication yes/' /etc/ssh/sshd_config

# Restart SSH service
systemctl restart sshd

# Get the Token for IMDSv2
TOKEN=$(curl -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")

# Get the Instance ID using the Token
INSTANCE_ID=$(curl -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)


# 3. Create the HTML page
cat > /var/www/html/index.html <<EOF
<!DOCTYPE html>
<html>

<head>
  <title>AltSchool Africa - Cloud Engineering</title>
  <style>
    body {
      font-family: 'Segoe UI', Arial, sans-serif;
      text-align: center;
      margin: 0;
      padding-top: 50px;
      /* Deep slate to charcoal gradient */
      background: radial-gradient(circle at center, #1a2a3a 0%, #0a0e14 100%);
      min-height: 100vh;
      color: #e0e0e0;
    }

    .card {
      /* Darker glassmorphism */
      background: rgba(20, 30, 40, 0.6);
      padding: 40px;
      border-radius: 12px;
      display: inline-block;
      backdrop-filter: blur(12px);
      -webkit-backdrop-filter: blur(12px);
      /* Cyan border glow */
      border: 1px solid rgba(0, 255, 255, 0.2);
      box-shadow: 0 10px 40px rgba(0, 0, 0, 0.5);
      max-width: 80%;
    }

    h1 {
      color: #ffffff;
      text-transform: uppercase;
      letter-spacing: 2px;
      margin-bottom: 10px;
    }

    hr {
      border: 0;
      height: 1px;
      background: linear-gradient(to right, transparent, #00f2fe, transparent);
      margin: 25px 0;
    }

    .info {
      /* Electric Cyan / Data Blue */
      color: #00f2fe;
      font-weight: bold;
      font-family: 'Courier New', monospace;
      text-shadow: 0 0 8px rgba(0, 242, 254, 0.5);
    }

    p {
      color: #b0bec5;
      line-height: 1.6;
    }

    strong {
      color: #ffffff;
    }

    ul {
      list-style: none;
      padding: 0;
    }

    li {
      margin-bottom: 15px;
      padding-left: 30px;
      position: relative;
    }

    li::before {
      content: "▹";
      position: absolute;
      left: 0;
      color: var(--accent-cyan);
      font-weight: bold;
    }

    .highlight {
      color: #ffffff;
      font-weight: 600;
    }
  </style>


</head>

<body>
  <div class='card'>
    <h1>Odo Kingsley Uchenna</h1>
    <p>Cloud Engineering Student - <strong>AltSchool Africa</strong></p>
    <P>Currently on my final semester, specializing in Cloud and DevOps Engineering.</p>
    <p>I have a strong passion for cloud technologies and am eager to apply my skills in real-world projects.</p>

    <hr>
    <P>Welcome to my <strong>TechCorp Web Server</strong> in month1 Terraform assessment page!</p>
    <p><strong>Current Instance ID: </strong> <span class='info'> $INSTANCE_ID</span></p>
            <h3>Month1 Assessment Requirements:</h3>
            <p>TechCorp is launching a new web application that requires a robust, production-ready environment:</p>
            
            <ul>
              <li><span class="highlight">High Availability:</span> Distributed architecture across multiple Availability Zones
                (AZs).</li>
              <li><span class="highlight">Network Isolation:</span> Secure segmentation using public and private subnets.</li>
              <li><span class="highlight">Traffic Management:</span> Elastic Load Balancing to distribute web traffic efficiently.
              </li>
              <li><span class="highlight">Administrative Security:</span> A dedicated Bastion Host for secure SSH/RDP access.</li>
              <li><span class="highlight">Scalability:</span> A flexible foundation designed to grow alongside the business.</li>
            </ul>
            <hr>
  </div>
</body>

</html>
EOF

# 4. Ensure permissions are correct for Apache to read the file
chown apache:apache /var/www/html/index.html