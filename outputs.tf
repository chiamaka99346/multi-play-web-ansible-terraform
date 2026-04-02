output "public_ips" {
  value = [for vm in aws_instance.main : vm.public_ip]
}

output "ssh_access_commands" {
  value = [
    for vm in aws_instance.main :
    "ssh -i ~/.ssh/id_ed25519 ubuntu@${vm.public_ip}"
  ]
}